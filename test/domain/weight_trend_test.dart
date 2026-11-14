import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/weight_trend.dart';

/// Chest press with the target 3x10.
const _threeByTen = SessionExercise(
  id: 1,
  sessionId: 99,
  exerciseId: 7,
  position: 0,
  targetSets: 3,
  targetReps: 10,
  notes: '',
);

const _noTargetReps = SessionExercise(
  id: 1,
  sessionId: 99,
  exerciseId: 7,
  position: 0,
  targetSets: 3,
  notes: '',
);

SetLog _set(double? weightKg, int reps) => SetLog(
  id: 0,
  sessionExerciseId: 1,
  setNumber: 1,
  reps: reps,
  weightKg: weightKg,
  completedAt: DateTime(2026, 11, 1),
);

/// Three sets of 10 reps at [weightKg].
List<SetLog> _threeTimesTen(double? weightKg) => [
  _set(weightKg, 10),
  _set(weightKg, 10),
  _set(weightKg, 10),
];

ExerciseSession _session(int novemberDay, List<SetLog> sets) =>
    (date: DateTime(2026, 11, novemberDay, 18), sets: sets);

WeightTrend? _trend(
  List<ExerciseSession> sessions, {
  SessionExercise target = _threeByTen,
}) => weightTrendOf(sessions, target: target, weightStep: 2.5);

void main() {
  test('is null without a session with a weight', () {
    final trend = _trend([_session(1, _threeTimesTen(null))]);

    expect(trend, isNull);
  });

  group('weight history', () {
    test('finds the last increase and the sessions at the weight', () {
      final trend = _trend([
        _session(1, _threeTimesTen(27.5)),
        _session(3, _threeTimesTen(30)),
        _session(8, [_set(30, 10), _set(30, 9), _set(30, 8)]),
      ])!;

      final increase = trend.lastIncrease!;
      expect(
        (increase.date, increase.fromKg, increase.toKg),
        (DateTime(2026, 11, 3, 18), 27.5, 30.0),
      );
      expect((trend.currentKg, trend.sessionsAtCurrent), (30.0, 2));
    });

    test('has no increase when the weight never went up', () {
      final trend = _trend([
        _session(1, _threeTimesTen(30)),
        _session(3, _threeTimesTen(30)),
        _session(5, _threeTimesTen(30)),
        _session(8, _threeTimesTen(30)),
      ])!;

      expect(trend.lastIncrease, isNull);
      expect((trend.currentKg, trend.sessionsAtCurrent), (30.0, 4));
    });

    test('uses the heaviest set as the work weight', () {
      final trend = _trend([
        _session(1, _threeTimesTen(30)),
        _session(3, [_set(20, 10), _set(32.5, 8)]),
      ])!;

      expect(trend.currentKg, 32.5);
      expect(trend.lastIncrease!.fromKg, 30.0);
    });

    test('skips a session without weights', () {
      final trend = _trend([
        _session(1, _threeTimesTen(27.5)),
        _session(2, _threeTimesTen(null)),
        _session(3, _threeTimesTen(30)),
      ])!;

      final increase = trend.lastIncrease!;
      expect(
        (increase.date, increase.fromKg, increase.toKg),
        (DateTime(2026, 11, 3, 18), 27.5, 30.0),
      );
      expect(trend.sessionsAtCurrent, 1);
    });
  });

  group('readiness', () {
    test('is an increase by one step when every set reached the target', () {
      final trend = _trend([_session(8, _threeTimesTen(30))])!;

      final readiness = trend.readiness as ReadyToIncrease;
      expect((readiness.nextKg, readiness.goal), (32.5, (sets: 3, reps: 10)));
    });

    test('is a hold with the last reps when one set missed the target', () {
      final trend = _trend([
        _session(8, [_set(30, 10), _set(30, 9), _set(30, 8)]),
      ])!;

      final readiness = trend.readiness as HoldWeight;
      expect(readiness.goal, (sets: 3, reps: 10));
      expect(readiness.lastReps, [10, 9, 8]);
    });

    test('is a hold when the last session used different weights', () {
      final trend = _trend([
        _session(8, [_set(30, 10), _set(30, 10), _set(27.5, 10)]),
      ])!;

      expect(trend.readiness, isA<HoldWeight>());
    });

    test('is unknown without target reps', () {
      final trend = _trend([
        _session(8, _threeTimesTen(30)),
      ], target: _noTargetReps)!;

      expect(trend.readiness, isA<UnknownReadiness>());
    });

    test('is unknown when the latest session has no weight', () {
      final trend = _trend([
        _session(3, _threeTimesTen(30)),
        _session(8, _threeTimesTen(null)),
      ])!;

      expect(trend.readiness, isA<UnknownReadiness>());
    });
  });

  group('progressionWeight', () {
    test('is one step above the shared weight', () {
      final next = progressionWeight(
        _threeByTen,
        _threeTimesTen(30),
        weightStep: 5,
      );

      expect(next, 35.0);
    });

    test('is null with fewer sets than the target', () {
      final next = progressionWeight(_threeByTen, [
        _set(30, 10),
        _set(30, 10),
      ], weightStep: 2.5);

      expect(next, isNull);
    });
  });
}
