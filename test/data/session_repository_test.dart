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
    int sessionId,
    int workSetIndex, {
    double weightStep = 2.5,
  }) async {
    return sessions.suggestionFor(
      target: await chestPress(sessionId),
      workSetIndex: workSetIndex,
      currentSessionId: sessionId,
      weightStep: weightStep,
    );
  }

  /// Sets the plan target of chest press to 3x10 @ 30 kg.
  Future<void> targetThreeByTen() async {
    final planExercise =
        (await plans.watchDayExercises((await firstDay()).id).first).first;
    await plans.savePlanExercise(
      dayId: planExercise.target.dayId,
      id: planExercise.target.id,
      exerciseId: planExercise.exercise.id,
      target: const ExerciseTarget(sets: 3, reps: 10, weightKg: 30),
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
    test('uses the set at the same index of the last session', () async {
      await finishedSession([_set30x10, _set32x8]);
      final current = await startDayOne();

      final suggestion = await suggest(current, 1);

      expect((suggestion.weightKg, suggestion.reps), (32.5, 8));
    });

    test('falls back to the last set when the index is past the end', () async {
      await finishedSession([_set30x10, _set32x8]);
      final current = await startDayOne();

      final suggestion = await suggest(current, 3);

      expect((suggestion.weightKg, suggestion.reps), (32.5, 8));
    });

    test('takes the reps from another session than the current one', () async {
      await finishedSession([_set30x10]);
      final current = await finishedSession([_set32x8]);

      final suggestion = await suggest(current, 0);

      expect(suggestion.reps, 10);
    });

    test('uses the plan targets without history', () async {
      final current = await startDayOne();

      final suggestion = await suggest(current, 0);

      expect((suggestion.weightKg, suggestion.reps), (30.0, 10));
    });

    test('ignores sets of an unfinished session', () async {
      final open = await startDayOne();
      await logSets(open, [_set32x8]);
      final current = await startDayOne();

      final suggestion = await suggest(current, 0);

      expect((suggestion.weightKg, suggestion.reps), (30.0, 10));
    });

    test('keeps the weight the user changed in this session', () async {
      await finishedSession([_set30x10, _set32x8]);
      final current = await startDayOne();
      await logSets(current, [(weight: 35.0, reps: 10)]);

      final suggestion = await suggest(current, 1);

      expect((suggestion.weightKg, suggestion.reps), (35.0, 8));
    });

    test('follows the history when the user kept its weight', () async {
      await finishedSession([_set30x10, _set32x8]);
      final current = await startDayOne();
      await logSets(current, [_set30x10]);

      final suggestion = await suggest(current, 1);

      expect((suggestion.weightKg, suggestion.reps), (32.5, 8));
    });

    test('keeps a weight changed from the plan target', () async {
      final current = await startDayOne();
      await logSets(current, [(weight: 35.0, reps: 10)]);

      final suggestion = await suggest(current, 1);

      expect((suggestion.weightKg, suggestion.reps), (35.0, 10));
    });

    group('progression', () {
      setUp(targetThreeByTen);

      test('adds the step when every set reached the target', () async {
        await finishedSession([_set30x10, _set30x10, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 0);

        expect(
          (suggestion.weightKg, suggestion.reps, suggestion.isProgression),
          (32.5, 10, true),
        );
      });

      test('uses the configured weight step', () async {
        await finishedSession([_set30x10, _set30x10, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 0, weightStep: 5);

        expect(suggestion.weightKg, 35.0);
      });

      test('does not fire when one set missed the target reps', () async {
        await finishedSession([_set30x10, (weight: 30.0, reps: 9), _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 0);

        expect(
          (suggestion.weightKg, suggestion.reps, suggestion.isProgression),
          (30.0, 10, false),
        );
      });

      test('does not fire for the sets after the first', () async {
        await finishedSession([_set30x10, _set30x10, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 1);

        expect(
          (suggestion.weightKg, suggestion.reps, suggestion.isProgression),
          (30.0, 10, false),
        );
      });

      test('does not fire with fewer sets than the target', () async {
        await finishedSession([_set30x10, _set30x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 0);

        expect(suggestion.isProgression, isFalse);
      });

      test('does not fire when the sets used different weights', () async {
        await finishedSession([_set30x10, _set30x10, _set20x10]);
        final current = await startDayOne();

        final suggestion = await suggest(current, 0);

        expect(suggestion.isProgression, isFalse);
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
