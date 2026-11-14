import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/domain/session_summary.dart';

final _start = DateTime(2026, 11, 12, 18);

SetLog _set({double? weightKg, int? reps, int? durationSeconds}) => SetLog(
  id: 1,
  sessionExerciseId: 1,
  setNumber: 1,
  reps: reps,
  weightKg: weightKg,
  durationSeconds: durationSeconds,
  completedAt: _start,
);

WorkoutSession _session({DateTime? finishedAt}) => WorkoutSession(
  id: 1,
  planName: 'Scheda',
  dayLabel: 'Giorno 1',
  startedAt: _start,
  finishedAt: finishedAt,
  notes: '',
);

Exercise _exercise(int id, String name) => Exercise(id: id, name: name);

SessionExerciseWithSets _row(
  int exerciseId,
  List<SetLog> sets, {
  int? replaces,
}) => SessionExerciseWithSets(
  target: SessionExercise(
    id: exerciseId,
    sessionId: 1,
    exerciseId: exerciseId,
    position: exerciseId,
    notes: '',
    replacesExerciseId: replaces,
  ),
  exercise: _exercise(exerciseId, 'Esercizio $exerciseId'),
  sets: sets,
);

/// A chest press comparison: today's weight × reps sets against one earlier
/// session per entry of [earlier].
ExerciseComparison _chestPress(
  List<(double, int)> today,
  List<List<(double, int)>> earlier,
) {
  List<SetLog> sets(List<(double, int)> lifts) => [
    for (final (weightKg, reps) in lifts) _set(weightKg: weightKg, reps: reps),
  ];
  return ExerciseComparison(
    exercise: _exercise(1, 'Chest press'),
    today: progressPointOf(_start, sets(today)),
    earlier: [
      for (final session in earlier)
        progressPointOf(DateTime(2026, 11, 5), sets(session)),
    ],
  );
}

/// `Esercizio [id]` with 40×10 today after 30×10 in one earlier session:
/// a weight record and a volume record.
ExerciseComparison _fortyAfterThirty(int id) => ExerciseComparison(
  exercise: _exercise(id, 'Esercizio $id'),
  today: progressPointOf(_start, [_set(weightKg: 40, reps: 10)]),
  earlier: [
    progressPointOf(DateTime(2026, 11, 5), [_set(weightKg: 30, reps: 10)]),
  ],
);

List<(DayRecordKind, String, double)> _lines(List<DayRecord>? records) => [
  for (final r in records!) (r.kind, r.exerciseName, r.valueKg),
];

void main() {
  group('formatWorkoutDuration', () {
    test('3900 seconds read 1 h 05 min', () {
      expect(
        formatWorkoutDuration(const Duration(seconds: 3900)),
        '1 h 05 min',
      );
    });

    test('2880 seconds read 48 min', () {
      expect(formatWorkoutDuration(const Duration(seconds: 2880)), '48 min');
    });

    test('exactly one hour reads 1 h 00 min', () {
      expect(formatWorkoutDuration(const Duration(hours: 1)), '1 h 00 min');
    });
  });

  group('volumeKgOf', () {
    test('adds weight × reps and skips timed sets and sets without weight', () {
      final volume = volumeKgOf([
        _set(weightKg: 30, reps: 10),
        _set(weightKg: 27.5, reps: 8),
        _set(reps: 12),
        _set(weightKg: 20, durationSeconds: 60),
      ]);

      expect(volume, 520);
    });
  });

  group('summarizeWorkout', () {
    test('a finished workout has duration, sets, volume and slots done', () {
      final summary = summarizeWorkout(
        _session(finishedAt: _start.add(const Duration(seconds: 2880))),
        [
          _row(1, [_set(weightKg: 30, reps: 10), _set(weightKg: 30, reps: 8)]),
          _row(2, []),
        ],
      );

      expect(summary.duration, const Duration(seconds: 2880));
      expect(summary.workSetCount, 2);
      expect(summary.volumeKg, 540);
      expect((summary.exercisesDone, summary.exercisesTotal), (1, 2));
    });

    test('an open workout has no duration', () {
      final summary = summarizeWorkout(_session(), [_row(1, [])]);

      expect(summary.duration, isNull);
    });

    test('a swapped exercise and the planned one it replaces are one slot', () {
      final summary = summarizeWorkout(_session(), [
        _row(1, []),
        _row(3, [_set(weightKg: 20, reps: 10)], replaces: 1),
        _row(2, []),
      ]);

      expect((summary.exercisesDone, summary.exercisesTotal), (1, 2));
    });
  });

  group('recordsOfTheDay', () {
    test('35 kg beats an earlier best of 32,5 kg', () {
      final records = recordsOfTheDay([
        _chestPress(
          [(35, 6)],
          [
            [(32.5, 6), (32.5, 6)],
          ],
        ),
      ]);

      expect(_lines(records), [(DayRecordKind.maxWeight, 'Chest press', 35.0)]);
    });

    test('the first session of an exercise has nothing to compare', () {
      final records = recordsOfTheDay([
        _chestPress([(35, 10)], []),
      ]);

      expect(records, isNull);
    });

    test('the same weight and reps as before is not a record', () {
      final records = recordsOfTheDay([
        _chestPress(
          [(32.5, 10)],
          [
            [(32.5, 10)],
          ],
        ),
      ]);

      expect(records, isEmpty);
    });

    test('more reps at the same weight are a new estimated 1RM', () {
      final records = recordsOfTheDay([
        _chestPress(
          [(30, 12)],
          [
            [(30, 10)],
          ],
        ),
      ]);

      expect(_lines(records), [
        (DayRecordKind.oneRepMax, 'Chest press', 42.0),
        (DayRecordKind.volume, 'Chest press', 360.0),
      ]);
    });

    test('a heavier weight hides the 1RM record that it implies', () {
      final records = recordsOfTheDay([
        _chestPress(
          [(35, 10)],
          [
            [(30, 10)],
          ],
        ),
      ]);

      expect(_lines(records), [
        (DayRecordKind.maxWeight, 'Chest press', 35.0),
        (DayRecordKind.volume, 'Chest press', 350.0),
      ]);
    });

    test('more sets at a known weight beat the best session volume', () {
      final records = recordsOfTheDay([
        _chestPress(
          [(30, 10), (30, 10), (30, 10)],
          [
            [(30, 10), (30, 10)],
            [(30, 10)],
          ],
        ),
      ]);

      expect(_lines(records), [(DayRecordKind.volume, 'Chest press', 900.0)]);
    });

    test('at most five lines show, heavier weights first', () {
      final records = recordsOfTheDay([
        _fortyAfterThirty(1),
        _fortyAfterThirty(2),
        _fortyAfterThirty(3),
      ]);

      expect(_lines(records), [
        (DayRecordKind.maxWeight, 'Esercizio 1', 40.0),
        (DayRecordKind.maxWeight, 'Esercizio 2', 40.0),
        (DayRecordKind.maxWeight, 'Esercizio 3', 40.0),
        (DayRecordKind.volume, 'Esercizio 1', 400.0),
        (DayRecordKind.volume, 'Esercizio 2', 400.0),
      ]);
    });
  });
}
