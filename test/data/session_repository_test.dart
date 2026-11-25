import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/domain/models.dart';

typedef _Set = ({double? weight, int? reps});

const _set30x10 = (weight: 30.0, reps: 10);
const _set32x8 = (weight: 32.5, reps: 8);
const _set20x10 = (weight: 20.0, reps: 10);

void main() {
  late AppDatabase db;
  late PlanRepository plans;
  late SessionRepository sessions;
  late DateTime clock;

  setUp(() {
    clock = DateTime(2026, 9, 1, 18);
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    plans = PlanRepository(db, now: () => clock);
    sessions = SessionRepository(db, now: () => clock);
  });

  tearDown(() => db.close());

  Future<PlanDay> firstDay() async {
    final plan = await plans.watchActivePlan().first;
    return (await plans.watchDays(plan!.id).first).first;
  }

  /// Chest press is the first exercise of Giorno 1.
  Future<SessionExercise> chestPress(int sessionId) async {
    final exercises = await sessions.watchSessionExercises(sessionId).first;
    return exercises.first.target;
  }

  Future<int> startDayOne() async =>
      sessions.startSession((await firstDay()).id);

  Future<void> logSets(int sessionId, List<_Set> sets) async {
    final target = await chestPress(sessionId);
    for (final set in sets) {
      clock = clock.add(const Duration(minutes: 2));
      await sessions.logSet(
        sessionExerciseId: target.id,
        weightKg: set.weight,
        reps: set.reps,
      );
    }
  }

  Future<int> finishedSession(List<_Set> sets) async {
    final id = await startDayOne();
    await logSets(id, sets);
    await sessions.finishSession(id);
    clock = clock.add(const Duration(days: 2));
    return id;
  }

  Future<SetSuggestion> suggest(
    int sessionId, {
    double weightStep = 2.5,
  }) async {
    return sessions.suggestionFor(
      target: await chestPress(sessionId),
      currentSessionId: sessionId,
      weightStep: weightStep,
    );
  }

  /// Sets the plan target of chest press to 4 sets @ 30 kg, without reps.
  Future<void> targetWithoutReps() async {
    final planExercise =
        (await plans.watchDayExercises((await firstDay()).id).first).first;
    await plans.savePlanExercise(
      dayId: planExercise.target.dayId,
      id: planExercise.target.id,
      exerciseId: planExercise.exercise.id,
      target: const ExerciseTarget(sets: 4, weightKg: 30),
    );
  }

  Future<List<SetLog>> chestPressSets(int sessionId) async {
    final exercises = await sessions.watchSessionExercises(sessionId).first;
    return exercises.first.sets;
  }

  test('a plan edit after the start does not change the session', () async {
    final id = await startDayOne();
    final planExercise =
        (await plans.watchDayExercises((await firstDay()).id).first).first;

    await plans.savePlanExercise(
      dayId: planExercise.target.dayId,
      id: planExercise.target.id,
      exerciseId: planExercise.exercise.id,
      target: const ExerciseTarget(sets: 5, reps: 8, weightKg: 40),
    );

    final target = await chestPress(id);
    expect(
      (target.targetSets, target.targetReps, target.targetWeightKg),
      (4, 10, 30.0),
    );
  });

  group('updateRestSeconds', () {
    test('changes the rest of the session exercise', () async {
      final id = await startDayOne();

      await sessions.updateRestSeconds((await chestPress(id)).id, 120);

      expect((await chestPress(id)).restSeconds, 120);
    });

    test('keeps the rest of the plan exercise', () async {
      final id = await startDayOne();

      await sessions.updateRestSeconds((await chestPress(id)).id, 120);

      final day = await plans.watchDayExercises((await firstDay()).id).first;
      expect(day.first.target.restSeconds, 60);
    });

    test('null removes the rest of the session exercise', () async {
      final id = await startDayOne();

      await sessions.updateRestSeconds((await chestPress(id)).id, null);

      expect((await chestPress(id)).restSeconds, isNull);
    });
  });

  group('suggestionFor', () {
    group('first set', () {
      test('uses the plan targets without history', () async {
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (30.0, 10));
      });

      test('ignores sets of an unfinished session', () async {
        final open = await startDayOne();
        await logSets(open, [_set32x8]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (30.0, 10));
      });

      test('adds the step when the last top set reached the reps', () async {
        await finishedSession([
          (weight: 32.5, reps: 10),
          (weight: 30.0, reps: 8),
        ]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (35.0, 10));
      });

      test('keeps the weight that went up in the last session', () async {
        await finishedSession([_set30x10]);
        await finishedSession([(weight: 32.5, reps: 10)]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 10));
      });

      test('uses the configured weight step', () async {
        await finishedSession([(weight: 32.5, reps: 10)]);
        final current = await startDayOne();

        final suggestion = await suggest(current, weightStep: 5);

        expect(suggestion.weightKg, 37.5);
      });

      test('keeps the last top set weight when it missed the reps', () async {
        await finishedSession([_set32x8, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 10));
      });

      test('ignores a heavier set after the top set', () async {
        await finishedSession([
          (weight: 30.0, reps: 8),
          (weight: 35.0, reps: 10),
        ]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (30.0, 10));
      });

      test('takes the last top set reps without target reps', () async {
        await targetWithoutReps();
        await finishedSession([_set32x8, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 8));
      });
    });

    group('following set', () {
      test('goes one step down after a set that missed the reps', () async {
        await finishedSession([(weight: 32.5, reps: 10)]);
        final current = await startDayOne();
        await logSets(current, [(weight: 35.0, reps: 7)]);

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 10));
      });

      test('keeps the weight after a set that reached the reps', () async {
        await finishedSession([(weight: 32.5, reps: 10)]);
        final current = await startDayOne();
        await logSets(current, [(weight: 35.0, reps: 10)]);

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (35.0, 10));
      });

      test('follows the latest set of this session', () async {
        final current = await startDayOne();
        await logSets(current, [
          (weight: 35.0, reps: 10),
          (weight: 35.0, reps: 8),
        ]);

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 10));
      });

      test('keeps the weight when one step down is not above zero', () async {
        final current = await startDayOne();
        await logSets(current, [(weight: 2.5, reps: 6)]);

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (2.5, 10));
      });

      test('keeps weight and reps without target reps', () async {
        await targetWithoutReps();
        final current = await startDayOne();
        await logSets(current, [_set32x8]);

        final suggestion = await suggest(current);

        expect((suggestion.weightKg, suggestion.reps), (32.5, 8));
      });
    });
  });

  group('lastPerformance', () {
    test('returns the date and sets of the latest other session', () async {
      await finishedSession([_set30x10]);
      await finishedSession([_set32x8, _set20x10]);
      final current = await startDayOne();
      final exerciseId = (await chestPress(current)).exerciseId;

      final last = await sessions.lastPerformance(
        exerciseId: exerciseId,
        currentSessionId: current,
      );

      expect(last!.date, DateTime(2026, 9, 3, 18, 2));
      expect(last.sets.map((s) => (s.weightKg, s.reps)), [
        (32.5, 8),
        (20.0, 10),
      ]);
    });

    test('is null without a finished session with sets', () async {
      final current = await startDayOne();
      await logSets(current, [_set30x10]);
      final exerciseId = (await chestPress(current)).exerciseId;

      final last = await sessions.lastPerformance(
        exerciseId: exerciseId,
        currentSessionId: current,
      );

      expect(last, isNull);
    });
  });

  group('weightTrend', () {
    test('orders the other sessions by start and skips the current', () async {
      final moved = await finishedSession([_set32x8]);
      await finishedSession([_set30x10]);
      final current = await finishedSession([(weight: 40.0, reps: 10)]);
      await sessions.shiftSessionDate(moved, DateTime(2026, 9, 10));

      final trend = await sessions.weightTrend(
        target: await chestPress(current),
        weightStep: 2.5,
      );

      final increase = trend!.lastIncrease!;
      expect(
        (increase.date, increase.fromKg, increase.toKg),
        (DateTime(2026, 9, 10, 18), 30.0, 32.5),
      );
      expect((trend.currentKg, trend.sessionsAtCurrent), (32.5, 1));
    });
  });

  test('deleting a set renumbers the remaining sets in time order', () async {
    final id = await startDayOne();
    await logSets(id, [_set30x10, _set32x8, _set20x10]);
    final second = (await chestPressSets(id))[1];

    await sessions.deleteSet(second.id);

    final remaining = await chestPressSets(id);
    expect(remaining.map((s) => (s.setNumber, s.weightKg)), [
      (1, 30.0),
      (2, 20.0),
    ]);
  });

  group('set RPE and note', () {
    test('updateSet stores the RPE and the note of a set', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10]);
      final set = (await chestPressSets(id)).single;

      await sessions.updateSet(
        set.copyWith(rpe: const Value(8.5), note: const Value('sedile 4')),
      );

      final stored = await sessions.getSet(set.id);
      expect((stored.rpe, stored.note), (8.5, 'sedile 4'));
    });

    test('updateSet clears the RPE and the note of a set', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10]);
      final set = (await chestPressSets(id)).single;
      await sessions.updateSet(
        set.copyWith(rpe: const Value(8.5), note: const Value('sedile 4')),
      );

      await sessions.updateSet(
        set.copyWith(rpe: const Value(null), note: const Value(null)),
      );

      final stored = await sessions.getSet(set.id);
      expect((stored.rpe, stored.note), (null, null));
    });

    test('a logged set has no RPE and no note', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10]);

      final set = (await chestPressSets(id)).single;

      expect((set.rpe, set.note), (null, null));
    });
  });

  test('shifting the date keeps the time of day and the gaps', () async {
    final id = await finishedSession([_set30x10, _set32x8]);

    await sessions.shiftSessionDate(id, DateTime(2026, 8, 20));

    final session = await sessions.getSession(id);
    final sets = await chestPressSets(id);
    expect(
      [
        session.startedAt,
        ...sets.map((s) => s.completedAt),
        session.finishedAt,
      ],
      [
        DateTime(2026, 8, 20, 18),
        DateTime(2026, 8, 20, 18, 2),
        DateTime(2026, 8, 20, 18, 4),
        DateTime(2026, 8, 20, 18, 4),
      ],
    );
  });

  group('finishSession', () {
    test('returns true and keeps a session with sets', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10]);
      clock = DateTime(2026, 9, 1, 19);

      final saved = await sessions.finishSession(id);

      final session = await sessions.getSession(id);
      expect((saved, session.finishedAt), (true, DateTime(2026, 9, 1, 19)));
    });

    test('returns false and deletes a session without sets', () async {
      final id = await startDayOne();

      final saved = await sessions.finishSession(id);

      final session = await sessions.watchSession(id).first;
      expect((saved, session), (false, null));
    });
  });

  group('finishSessionAtLastSet', () {
    test('closes the session at the time of its last set', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10, _set32x8]);
      clock = DateTime(2026, 9, 3, 9);

      final saved = await sessions.finishSessionAtLastSet(id);

      final session = await sessions.getSession(id);
      expect((saved, session.finishedAt), (true, DateTime(2026, 9, 1, 18, 4)));
    });

    test('deletes a session without sets', () async {
      final id = await startDayOne();
      clock = DateTime(2026, 9, 3, 9);

      final saved = await sessions.finishSessionAtLastSet(id);

      final session = await sessions.watchSession(id).first;
      expect((saved, session), (false, null));
    });
  });

  group('closeStaleSessions', () {
    test(
      'closes a session idle for more than 3 hours at its last set',
      () async {
        final id = await startDayOne();
        await logSets(id, [_set30x10]);
        clock = DateTime(2026, 9, 1, 21, 3);

        final closed = await sessions.closeStaleSessions();

        final session = await sessions.getSession(id);
        expect(closed, [id]);
        expect(session.finishedAt, DateTime(2026, 9, 1, 18, 2));
      },
    );

    test('keeps open a session idle for 3 hours or less', () async {
      final id = await startDayOne();
      await logSets(id, [_set30x10]);
      clock = DateTime(2026, 9, 1, 21, 2);

      final closed = await sessions.closeStaleSessions();

      final session = await sessions.getSession(id);
      expect(closed, isEmpty);
      expect(session.finishedAt, isNull);
    });

    test('deletes a stale session without sets', () async {
      final id = await startDayOne();
      clock = DateTime(2026, 9, 1, 21, 1);

      final closed = await sessions.closeStaleSessions();

      final session = await sessions.watchSession(id).first;
      expect(closed, [id]);
      expect(session, isNull);
    });
  });

  group('watchLastDayDates', () {
    test('maps each day to the start of its latest session', () async {
      await finishedSession([_set30x10]);
      await finishedSession([_set32x8]);
      final plan = await plans.watchActivePlan().first;

      final dates = await sessions.watchLastDayDates(plan!.id).first;

      expect(dates, {(await firstDay()).id: DateTime(2026, 9, 3, 18, 2)});
    });

    test('ignores a finished session without sets', () async {
      final id = await startDayOne();
      await (db.update(db.workoutSessions)..where((s) => s.id.equals(id)))
          .write(WorkoutSessionsCompanion(finishedAt: Value(clock)));
      final plan = await plans.watchActivePlan().first;

      final dates = await sessions.watchLastDayDates(plan!.id).first;

      expect(dates, isEmpty);
    });
  });

  group('progressFor', () {
    test('max weight and volume count every set', () async {
      final id = await finishedSession([_set20x10, _set30x10, _set32x8]);
      final exerciseId = (await chestPress(id)).exerciseId;

      final points = await sessions.progressFor(exerciseId);

      expect(points.map((p) => (p.date, p.maxWeightKg, p.volumeKg)), [
        (DateTime(2026, 9, 1, 18), 32.5, 760.0),
      ]);
    });

    test('an unfinished session is excluded', () async {
      final finished = await finishedSession([_set30x10]);
      final open = await startDayOne();
      await logSets(open, [_set32x8]);
      final exerciseId = (await chestPress(finished)).exerciseId;

      final points = await sessions.progressFor(exerciseId);

      expect(points.map((p) => p.maxWeightKg), [30.0]);
    });
  });

  test('a finished session sums every set and its volume', () async {
    await finishedSession([_set20x10, _set30x10, _set32x8]);

    final summaries = await sessions.watchFinishedSessions().first;

    expect(
      summaries.map((s) => (s.session.dayLabel, s.workSetCount, s.volumeKg)),
      [('Giorno 1 (Petto, Spalle, Tricipiti)', 3, 760.0)],
    );
  });

  test('the finished sessions hide an old session without sets', () async {
    final id = await startDayOne();
    await (db.update(db.workoutSessions)..where((s) => s.id.equals(id))).write(
      WorkoutSessionsCompanion(finishedAt: Value(clock)),
    );

    final summaries = await sessions.watchFinishedSessions().first;

    expect(summaries, isEmpty);
  });

  test('tracked exercises show the latest weighted work set', () async {
    await finishedSession([_set30x10]);
    await finishedSession([_set32x8]);

    final tracked = await sessions.watchTrackedExercises().first;

    expect(
      tracked.map((t) => (t.exercise.name, t.lastSet.weightKg, t.lastDate)),
      [('Chest press', 32.5, DateTime(2026, 9, 3, 18, 2))],
    );
  });
}
