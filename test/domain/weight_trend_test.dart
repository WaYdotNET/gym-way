import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/weight_trend.dart';

/// Chest press with the target 4x10.
const _fourByTen = SessionExercise(
  id: 1,
  sessionId: 99,
  exerciseId: 7,
  position: 0,
  targetSets: 4,
  targetReps: 10,
  notes: '',
);

const _noTargetReps = SessionExercise(
  id: 1,
  sessionId: 99,
  exerciseId: 7,
  position: 0,
  targetSets: 4,
  notes: '',
);

typedef _Set = (double? kg, int reps);

/// The sets of one session, numbered 1..n in list order.
List<SetLog> _sets(List<_Set> sets) => [
  for (final (index, (kg, reps)) in sets.indexed)
    SetLog(
      id: index,
      sessionExerciseId: 1,
      setNumber: index + 1,
      reps: reps,
      weightKg: kg,
      completedAt: DateTime(2026, 11, 1),
    ),
];

/// A reverse pyramid whose top set at [topKg] reached 10 reps.
List<SetLog> _reached(double topKg) =>
    _sets([(topKg, 10), (topKg - 2.5, 10), (topKg - 2.5, 9)]);

/// A reverse pyramid whose top set at [topKg] missed the 10 reps.
List<SetLog> _missed(double topKg) =>
    _sets([(topKg, 8), (topKg - 2.5, 10), (topKg - 2.5, 10)]);

ExerciseSession _session(int novemberDay, List<SetLog> sets) =>
    (date: DateTime(2026, 11, novemberDay, 18), sets: sets);

WeightTrend? _trend(
  List<ExerciseSession> sessions, {
  SessionExercise target = _fourByTen,
}) => weightTrendOf(sessions, target: target, weightStep: 2.5);

WeightReadiness _readinessOf(List<ExerciseSession> sessions) =>
    _trend(sessions)!.readiness;

void main() {
  test('is null without a session with a weight', () {
    final trend = _trend([
      _session(1, _sets([(null, 10), (null, 10)])),
    ]);

    expect(trend, isNull);
  });

  group('topSetOf', () {
    test('is the set with the lowest set number and a weight', () {
      final top = topSetOf(_sets([(null, 12), (30, 8), (35, 6)]));

      expect((top!.setNumber, top.weightKg), (2, 30.0));
    });

    test('is null when no set has a weight', () {
      expect(topSetOf(_sets([(null, 12)])), isNull);
    });
  });

  group('top set history', () {
    test('finds the last increase and the sessions at the weight', () {
      final trend = _trend([
        _session(1, _reached(30)),
        _session(3, _reached(32.5)),
        _session(8, _missed(32.5)),
      ])!;

      final increase = trend.lastIncrease!;
      expect(
        (increase.date, increase.fromKg, increase.toKg),
        (DateTime(2026, 11, 3, 18), 30.0, 32.5),
      );
      expect((trend.currentKg, trend.sessionsAtCurrent), (32.5, 2));
      expect(trend.currentSince, DateTime(2026, 11, 3, 18));
    });

    test('has no increase when the top set never went up', () {
      final trend = _trend([
        _session(1, _missed(30)),
        _session(3, _missed(30)),
      ])!;

      expect(trend.lastIncrease, isNull);
      expect((trend.currentKg, trend.sessionsAtCurrent), (30.0, 2));
    });

    test('ignores a heavier set that is not the first', () {
      final trend = _trend([
        _session(1, _sets([(30, 10)])),
        _session(3, _sets([(30, 8), (35, 6)])),
      ])!;

      expect((trend.currentKg, trend.lastIncrease), (30.0, null));
    });

    test('skips a session without weights', () {
      final trend = _trend([
        _session(1, _reached(27.5)),
        _session(2, _sets([(null, 10)])),
        _session(3, _reached(30)),
      ])!;

      final increase = trend.lastIncrease!;
      expect((increase.fromKg, increase.toKg), (27.5, 30.0));
      expect(trend.sessionsAtCurrent, 1);
    });
  });

  group('readiness', () {
    test('is an increase by one step when the top set reached the reps', () {
      final readiness = _readinessOf([_session(8, _reached(32.5))]);

      final ready = readiness as ReadyToIncrease;
      expect((ready.nextKg, ready.topKg, ready.topReps), (35.0, 32.5, 10));
    });

    test('is an increase when only the later sets missed the reps', () {
      final readiness = _readinessOf([
        _session(8, _sets([(32.5, 10), (30, 7), (27.5, 6)])),
      ]);

      expect((readiness as ReadyToIncrease).nextKg, 35.0);
    });

    test('is a hold when the top set missed the reps', () {
      final readiness = _readinessOf([_session(8, _missed(32.5))]);

      final hold = readiness as HoldWeight;
      expect((hold.topKg, hold.topReps, hold.targetReps), (32.5, 8, 10));
    });

    test('is a hold when a heavier later set reached the reps', () {
      final readiness = _readinessOf([
        _session(8, _sets([(30, 8), (35, 10)])),
      ]);

      expect((readiness as HoldWeight).topKg, 30.0);
    });

    test('is unknown without target reps', () {
      final readiness = _trend([
        _session(8, _reached(30)),
      ], target: _noTargetReps)!.readiness;

      expect(readiness, isA<UnknownReadiness>());
    });

    test('is unknown when the latest session has no weight', () {
      final readiness = _readinessOf([
        _session(3, _reached(30)),
        _session(8, _sets([(null, 10)])),
      ]);

      expect(readiness, isA<UnknownReadiness>());
    });

    test('is a consolidation when the top set weight just went up', () {
      final readiness = _readinessOf([
        _session(1, _reached(30)),
        _session(8, _reached(32.5)),
      ]);

      final consolidate = readiness as ConsolidateWeight;
      expect((consolidate.topKg, consolidate.topReps), (32.5, 10));
    });

    test('is an increase at the second workout at the new weight', () {
      final readiness = _readinessOf([
        _session(1, _reached(30)),
        _session(8, _reached(32.5)),
        _session(15, _reached(32.5)),
      ]);

      expect((readiness as ReadyToIncrease).nextKg, 35.0);
    });

    test('is a hold when the top set missed the reps after an increase', () {
      final readiness = _readinessOf([
        _session(1, _reached(30)),
        _session(8, _missed(32.5)),
      ]);

      final hold = readiness as HoldWeight;
      expect((hold.topKg, hold.topReps), (32.5, 8));
    });

    test('is an increase when the top set weight went down', () {
      final readiness = _readinessOf([
        _session(1, _reached(32.5)),
        _session(8, _reached(30)),
      ]);

      expect((readiness as ReadyToIncrease).nextKg, 32.5);
    });
  });

  group('stall', () {
    /// The November [days], each with a missed top set at [topKg].
    List<ExerciseSession> missedAt(double topKg, List<int> days) => [
      for (final day in days) _session(day, _missed(topKg)),
    ];

    test('comes after 3 missed workouts at the same top weight', () {
      final readiness = _readinessOf(missedAt(30, [1, 3, 5]));

      final stalled = readiness as Stalled;
      expect(
        (stalled.topKg, stalled.workouts, stalled.targetReps),
        (30.0, 3, 10),
      );
    });

    test('counts every missed workout past 3', () {
      final readiness = _readinessOf(missedAt(30, [1, 3, 5, 8]));

      expect((readiness as Stalled).workouts, 4);
    });

    test('is a hold after only 2 missed workouts', () {
      final readiness = _readinessOf(missedAt(30, [3, 5]));

      expect(readiness, isA<HoldWeight>());
    });

    test('starts again from zero after an increase', () {
      final readiness = _readinessOf([
        ...missedAt(30, [1, 3]),
        _session(5, _reached(30)),
        ...missedAt(32.5, [8, 10]),
      ]);

      expect((readiness as HoldWeight).topKg, 32.5);
    });

    test('is not a stall when a workout in between reached the reps', () {
      final readiness = _readinessOf([
        ...missedAt(30, [1]),
        _session(3, _sets([(30, 10)])),
        ...missedAt(30, [5, 8]),
      ]);

      expect(readiness, isA<HoldWeight>());
    });
  });

  group('weightHistoryOf', () {
    test('lists the workouts with a weight newest first', () {
      final history = weightHistoryOf([
        _session(1, _reached(27.5)),
        _session(2, _sets([(null, 10)])),
        _session(3, _missed(30)),
      ]);

      expect(history.map((e) => (e.date.day, e.topKg)).toList(), [
        (3, 30.0),
        (1, 27.5),
      ]);
    });

    test('splits the top set from the other sets', () {
      final history = weightHistoryOf([
        _session(3, _sets([(null, 12), (32.5, 10), (30, 9)])),
      ]);

      final entry = history.single;
      expect(entry.topSet.weightKg, 32.5);
      expect(entry.otherSets.map((s) => (s.weightKg, s.reps)), [
        (null, 12),
        (30.0, 9),
      ]);
    });

    test('marks only the workouts where the top set went up', () {
      final history = weightHistoryOf([
        _session(1, _reached(30)),
        _session(3, _reached(32.5)),
        _session(5, _missed(32.5)),
        _session(8, _sets([(30, 10), (35, 10)])),
      ]);

      expect(history.map((e) => e.isIncrease).toList(), [
        false,
        false,
        true,
        false,
      ]);
    });
  });

  group('progressionWeight', () {
    test('is one step above the top set that reached the reps', () {
      final next = progressionWeight(_fourByTen, _reached(30), weightStep: 5);

      expect(next, 35.0);
    });

    test('does not need the target sets', () {
      final next = progressionWeight(
        _fourByTen,
        _sets([(30, 10)]),
        weightStep: 2.5,
      );

      expect(next, 32.5);
    });

    test('is null when the top set missed the reps', () {
      final next = progressionWeight(_fourByTen, _missed(30), weightStep: 2.5);

      expect(next, isNull);
    });

    test('is null when the top set weight just went up', () {
      final next = progressionWeight(
        _fourByTen,
        _reached(32.5),
        weightStep: 2.5,
        previousTopKg: 30,
      );

      expect(next, isNull);
    });

    test('is one step up when the top set weight stayed', () {
      final next = progressionWeight(
        _fourByTen,
        _reached(32.5),
        weightStep: 2.5,
        previousTopKg: 32.5,
      );

      expect(next, 35.0);
    });
  });

  group('nextSetWeight', () {
    double? next(List<SetLog> history, {SetLog? previous}) => nextSetWeight(
      _fourByTen,
      history: history,
      previous: previous,
      weightStep: 2.5,
    );

    test('the first set goes one step up from a reached top set', () {
      expect(next(_reached(30)), 32.5);
    });

    test('the first set keeps a missed top set weight', () {
      expect(next(_missed(30)), 30);
    });

    test('the first set without history is the plan weight', () {
      const target = SessionExercise(
        id: 1,
        sessionId: 99,
        exerciseId: 7,
        position: 0,
        targetSets: 4,
        targetReps: 10,
        targetWeightKg: 30,
        notes: '',
      );

      final weight = nextSetWeight(
        target,
        history: const [],
        previous: null,
        weightStep: 2.5,
      );

      expect(weight, 30);
    });

    test('a set after a reached set keeps its weight', () {
      final previous = _sets([(32.5, 10)]).single;

      expect(next(_reached(30), previous: previous), 32.5);
    });

    test('a set after a missed set goes one step down', () {
      final previous = _sets([(32.5, 8)]).single;

      expect(next(_reached(30), previous: previous), 30);
    });

    test('a step down never reaches zero', () {
      final previous = _sets([(2.5, 8)]).single;

      expect(next(const [], previous: previous), 2.5);
    });

    test('the first set keeps a weight that just went up', () {
      final weight = nextSetWeight(
        _fourByTen,
        history: _reached(32.5),
        previous: null,
        weightStep: 2.5,
        previousTopKg: 30,
      );

      expect(weight, 32.5);
    });

    test('the first set goes up after a weight that went down', () {
      final weight = nextSetWeight(
        _fourByTen,
        history: _reached(30),
        previous: null,
        weightStep: 2.5,
        previousTopKg: 32.5,
      );

      expect(weight, 32.5);
    });
  });
}
