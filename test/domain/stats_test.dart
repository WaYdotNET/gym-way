import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/domain/stats.dart';

SetLog _set({double? weightKg, int? reps, int? durationSeconds}) => SetLog(
  id: 1,
  sessionExerciseId: 1,
  setNumber: 1,
  reps: reps,
  weightKg: weightKg,
  durationSeconds: durationSeconds,
  completedAt: DateTime(2026, 11, 2, 18),
);

ProgressPoint _point(DateTime date, List<SetLog> sets) =>
    ProgressPoint(date: date, maxWeightKg: 0, volumeKg: 0, workSets: sets);

Exercise _exercise(String? primary, String? secondary) => Exercise(
  id: 1,
  name: 'Panca',
  primaryMuscle: primary,
  secondaryMuscles: secondary,
);

void main() {
  group('weekStartOf', () {
    test('a Wednesday afternoon belongs to the Monday before', () {
      expect(
        weekStartOf(DateTime(2026, 11, 11, 15, 30)),
        DateTime(2026, 11, 9),
      );
    });

    test('Monday 00:00 starts its own week', () {
      expect(weekStartOf(DateTime(2026, 11, 9)), DateTime(2026, 11, 9));
    });

    test('Sunday 23:59 still belongs to the week that started on Monday', () {
      expect(weekStartOf(DateTime(2026, 11, 8, 23, 59)), DateTime(2026, 11, 2));
    });

    test('the week across the October clock change ends at midnight', () {
      expect(nextWeekStart(DateTime(2026, 10, 19)), DateTime(2026, 10, 26));
    });
  });

  group('tallyMuscleVolume', () {
    test('a set counts 1 for the primary and 0.5 for each secondary', () {
      final volumes = tallyMuscleVolume([
        (_exercise('chest', 'triceps,shoulders'), 3),
        (_exercise('triceps', ''), 2),
      ]);

      expect(
        [for (final v in volumes) (v.muscle, v.sets)],
        [('triceps', 3.5), ('chest', 3.0), ('shoulders', 1.5)],
      );
    });

    test('a secondary equal to the primary counts only as primary', () {
      final volumes = tallyMuscleVolume([(_exercise('chest', 'chest'), 4)]);

      expect([for (final v in volumes) (v.muscle, v.sets)], [('chest', 4.0)]);
    });

    test('an exercise without a primary muscle counts its secondaries', () {
      final volumes = tallyMuscleVolume([(_exercise(null, 'biceps'), 2)]);

      expect([for (final v in volumes) (v.muscle, v.sets)], [('biceps', 1.0)]);
    });
  });

  group('estimatedOneRepMaxKg', () {
    test('100 kg for 5 reps estimates 116.67 kg', () {
      expect(estimatedOneRepMaxKg(100, 5), closeTo(116.667, 0.001));
    });

    test('60 kg for 12 reps estimates 84 kg', () {
      expect(estimatedOneRepMaxKg(60, 12), closeTo(84, 1e-9));
    });

    test('a single rep is the weight itself', () {
      expect(estimatedOneRepMaxKg(100, 1), 100);
    });
  });

  group('roundToHalfKg', () {
    test('116.67 kg rounds down to 116.5 kg', () {
      expect(roundToHalfKg(116.667), 116.5);
    });

    test('84.3 kg rounds up to 84.5 kg', () {
      expect(roundToHalfKg(84.3), 84.5);
    });
  });

  group('exerciseRecords', () {
    test('the 1RM is the best estimate over all the sets', () {
      final records = exerciseRecords([
        _point(DateTime(2026, 10, 1), [_set(weightKg: 60, reps: 12)]),
        _point(DateTime(2026, 10, 8), [_set(weightKg: 100, reps: 5)]),
      ])!;

      expect(roundToHalfKg(records.oneRepMaxKg), 116.5);
    });

    test('the max weight keeps the most reps and the first date', () {
      final records = exerciseRecords([
        _point(DateTime(2026, 10, 1), [
          _set(weightKg: 80, reps: 6),
          _set(weightKg: 80, reps: 8),
        ]),
        _point(DateTime(2026, 10, 8), [_set(weightKg: 80, reps: 8)]),
        _point(DateTime(2026, 10, 15), [_set(weightKg: 70, reps: 12)]),
      ])!;

      expect(
        (records.maxWeightKg, records.repsAtMaxWeight, records.maxWeightDate),
        (80.0, 8, DateTime(2026, 10, 1)),
      );
    });

    test('a timed set with a weight is not a record', () {
      final records = exerciseRecords([
        _point(DateTime(2026, 10, 1), [
          _set(weightKg: 20, durationSeconds: 60),
          _set(weightKg: 10, reps: 10),
        ]),
      ])!;

      expect(records.maxWeightKg, 10);
    });

    test('no weight × reps set gives no records', () {
      final records = exerciseRecords([
        _point(DateTime(2026, 10, 1), [
          _set(weightKg: 20, durationSeconds: 60),
        ]),
      ]);

      expect(records, isNull);
    });
  });

  group('ProgressPeriod.filter', () {
    final points = [
      _point(DateTime(2025, 11, 9, 18), const []),
      _point(DateTime(2026, 8, 9, 18), const []),
      _point(DateTime(2026, 10, 10), const []),
      _point(DateTime(2026, 11, 1, 18), const []),
    ];
    final now = DateTime(2026, 11, 10, 12);

    test('1 mese starts at midnight of the same day one month ago', () {
      final shown = ProgressPeriod.month.filter(points, now);

      expect(
        [for (final p in shown) p.date],
        [DateTime(2026, 10, 10), DateTime(2026, 11, 1, 18)],
      );
    });

    test('1 anno excludes a session one year and one day back', () {
      final shown = ProgressPeriod.year.filter(points, now);

      expect(shown, hasLength(3));
    });

    test('Tutto keeps every point', () {
      final shown = ProgressPeriod.all.filter(points, now);

      expect(shown, hasLength(4));
    });
  });

  group('monthGrid', () {
    final grid = monthGrid(DateTime(2026, 11));

    test('November 2026 starts on Monday 26 October', () {
      expect(grid.first, DateTime(2026, 10, 26));
    });

    test('November 2026 ends on Sunday 6 December after six weeks', () {
      expect((grid.last, grid.length), (DateTime(2026, 12, 6), 42));
    });

    test('the October clock change keeps every day at midnight', () {
      final october = monthGrid(DateTime(2026, 10));

      expect(october.sublist(27, 29), [
        DateTime(2026, 10, 25),
        DateTime(2026, 10, 26),
      ]);
    });
  });

  group('sessionsPerDay', () {
    test('two sessions on one day count 2 on its midnight', () {
      final counts = sessionsPerDay([
        DateTime(2026, 11, 10, 7, 30),
        DateTime(2026, 11, 10, 18),
        DateTime(2026, 11, 12, 19),
      ]);

      expect(counts, {DateTime(2026, 11, 10): 2, DateTime(2026, 11, 12): 1});
    });
  });

  group('weeklyTarget', () {
    test('a plan of 4 days asks 4 sessions a week', () {
      expect(weeklyTarget(4), 4);
    });

    test('a plan of 9 days asks at most 7 sessions a week', () {
      expect(weeklyTarget(9), 7);
    });

    test('no active plan asks 3 sessions a week', () {
      expect(weeklyTarget(null), 3);
    });

    test('an active plan without days asks 3 sessions a week', () {
      expect(weeklyTarget(0), 3);
    });
  });

  group('weeklyStreak', () {
    /// Saturday 14 November 2026, in the week of Monday 9 November.
    final today = DateTime(2026, 11, 14);

    test('three full weeks and a current week at 1 of 3 make 3', () {
      final streak = weeklyStreak(
        [
          DateTime(2026, 10, 19, 18),
          DateTime(2026, 10, 21, 18),
          DateTime(2026, 10, 23, 18),
          DateTime(2026, 10, 26, 18),
          DateTime(2026, 10, 28, 18),
          DateTime(2026, 10, 30, 18),
          DateTime(2026, 11, 2, 18),
          DateTime(2026, 11, 4, 18),
          DateTime(2026, 11, 6, 18),
          DateTime(2026, 11, 10, 18),
        ],
        today: today,
        target: 3,
      );

      expect((streak.weeks, streak.thisWeek), (3, 1));
    });

    test('a week with 2 of 3 sessions breaks the streak', () {
      final streak = weeklyStreak(
        [
          DateTime(2026, 10, 19, 18),
          DateTime(2026, 10, 21, 18),
          DateTime(2026, 10, 23, 18),
          DateTime(2026, 10, 26, 18),
          DateTime(2026, 10, 28, 18),
          DateTime(2026, 11, 2, 18),
          DateTime(2026, 11, 4, 18),
          DateTime(2026, 11, 6, 18),
          DateTime(2026, 11, 10, 18),
        ],
        today: today,
        target: 3,
      );

      expect(streak.weeks, 1);
    });

    test('the current week counts once it reaches the target', () {
      final streak = weeklyStreak(
        [
          DateTime(2026, 11, 2, 18),
          DateTime(2026, 11, 4, 18),
          DateTime(2026, 11, 6, 18),
          DateTime(2026, 11, 9, 18),
          DateTime(2026, 11, 11, 18),
          DateTime(2026, 11, 13, 18),
        ],
        today: today,
        target: 3,
      );

      expect((streak.weeks, streak.thisWeek), (2, 3));
    });

    test('a session on Sunday 23:30 counts in the week that it ends', () {
      final streak = weeklyStreak(
        [
          DateTime(2026, 11, 2, 18),
          DateTime(2026, 11, 4, 18),
          DateTime(2026, 11, 8, 23, 30),
        ],
        today: today,
        target: 3,
      );

      expect((streak.weeks, streak.thisWeek), (1, 0));
    });
  });
}
