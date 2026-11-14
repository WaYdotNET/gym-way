import 'dart:math' as math;

import '../data/database.dart';
import 'models.dart';

/// Monday 00:00 local time of the week that contains [local].
DateTime weekStartOf(DateTime local) =>
    DateTime(local.year, local.month, local.day - (local.weekday - 1));

/// Monday 00:00 local time of the week after the one that starts at
/// [weekStart]. The calendar constructor keeps midnight across a daylight
/// saving change, where adding seven days of 24 hours does not.
DateTime nextWeekStart(DateTime weekStart) =>
    DateTime(weekStart.year, weekStart.month, weekStart.day + 7);

/// Monday 00:00 local time of the week before the one that starts at
/// [weekStart].
DateTime previousWeekStart(DateTime weekStart) =>
    DateTime(weekStart.year, weekStart.month, weekStart.day - 7);

/// The sets of one muscle group in a period: 1 for each set of an exercise
/// with the group as primary muscle, 0.5 for each set with the group as a
/// secondary muscle.
class MuscleVolume {
  const MuscleVolume({required this.muscle, required this.sets});

  /// free-exercise-db muscle key, for example `chest` or `lower back`.
  final String muscle;
  final double sets;
}

/// Share of a set that a secondary muscle gets.
const secondaryMuscleShare = 0.5;

/// Adds up the sets of each exercise into sets per muscle group, most sets
/// first. Groups with the same sets are in key order, so the order is
/// stable.
List<MuscleVolume> tallyMuscleVolume(
  Iterable<(Exercise, int)> setsPerExercise,
) {
  final totals = <String, double>{};
  for (final (exercise, sets) in setsPerExercise) {
    for (final (muscle, share) in _muscleShares(exercise)) {
      totals[muscle] = (totals[muscle] ?? 0) + sets * share;
    }
  }
  final volumes = [
    for (final MapEntry(:key, :value) in totals.entries)
      MuscleVolume(muscle: key, sets: value),
  ];
  return volumes..sort(_mostSetsFirst);
}

/// The muscles that one set of [exercise] trains, with their share of the
/// set. A muscle counts in one role only, as on the muscle map of the
/// exercise.
Iterable<(String, double)> _muscleShares(Exercise exercise) sync* {
  final primary = exercise.primaryMuscle;
  if (primary != null) yield (primary, 1);
  final secondary = exercise.secondaryMuscleKeys.toSet()..remove(primary);
  for (final muscle in secondary) {
    yield (muscle, secondaryMuscleShare);
  }
}

int _mostSetsFirst(MuscleVolume a, MuscleVolume b) {
  final bySets = b.sets.compareTo(a.sets);
  return bySets != 0 ? bySets : a.muscle.compareTo(b.muscle);
}

/// Estimated one-repetition maximum with the Epley formula
/// `w * (1 + reps / 30)`. One repetition is the weight itself.
double estimatedOneRepMaxKg(double weightKg, int reps) {
  if (reps <= 1) return weightKg;
  return weightKg * (1 + reps / 30);
}

/// [kg] to the nearest 0.5 kg step, the smallest step of the plates.
double roundToHalfKg(double kg) => (kg * 2).round() / 2;

/// The all-time bests of one exercise, from its weight × reps sets.
class ExerciseRecords {
  const ExerciseRecords({
    required this.maxWeightKg,
    required this.repsAtMaxWeight,
    required this.maxWeightDate,
    required this.oneRepMaxKg,
  });

  final double maxWeightKg;

  /// The most repetitions done with [maxWeightKg].
  final int repsAtMaxWeight;

  /// The first session that reached [maxWeightKg] with [repsAtMaxWeight].
  final DateTime maxWeightDate;

  /// The highest Epley estimate over all the sets, not rounded.
  final double oneRepMaxKg;
}

typedef _Lift = ({DateTime date, double weightKg, int reps});

/// The records of the sets in [points], oldest point first. Null when no
/// set has both a weight and repetitions: a timed set has no 1RM.
ExerciseRecords? exerciseRecords(List<ProgressPoint> points) {
  final lifts = [
    for (final point in points)
      for (final set in point.workSets)
        if (_isWeightLift(set))
          (date: point.date, weightKg: set.weightKg!, reps: set.reps!),
  ];
  if (lifts.isEmpty) return null;
  final heaviest = lifts.reduce(_heavierLift);
  final oneRepMax = lifts
      .map((lift) => estimatedOneRepMaxKg(lift.weightKg, lift.reps))
      .reduce(math.max);
  return ExerciseRecords(
    maxWeightKg: heaviest.weightKg,
    repsAtMaxWeight: heaviest.reps,
    maxWeightDate: heaviest.date,
    oneRepMaxKg: oneRepMax,
  );
}

bool _isWeightLift(SetLog set) {
  final hasWeight = (set.weightKg ?? 0) > 0;
  final hasReps = (set.reps ?? 0) > 0;
  return set.durationSeconds == null && hasWeight && hasReps;
}

/// More weight wins, then more repetitions. On a full tie the earlier lift
/// stays, so the date is the first time the record was set.
_Lift _heavierLift(_Lift best, _Lift other) {
  if (other.weightKg != best.weightKg) {
    return other.weightKg > best.weightKg ? other : best;
  }
  return other.reps > best.reps ? other : best;
}

/// How far back the progress chart and the session list of an exercise go.
enum ProgressPeriod {
  month(1),
  threeMonths(3),
  year(12),
  all(null);

  const ProgressPeriod(this.months);

  /// Calendar months back from today. Null means every point.
  final int? months;

  /// The points from local midnight of the same calendar day [months] ago
  /// onwards.
  List<ProgressPoint> filter(List<ProgressPoint> points, DateTime now) {
    final months = this.months;
    if (months == null) return points;
    final from = DateTime(now.year, now.month - months, now.day);
    return [
      for (final point in points)
        if (!point.date.isBefore(from)) point,
    ];
  }
}

/// Local midnight of the day of [moment].
DateTime localDay(DateTime moment) {
  final local = moment.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The days of the calendar page of the month of [month], Monday first:
/// full weeks from the Monday on or before the 1st to the Sunday on or
/// after the last day. Each day is at local midnight.
List<DateTime> monthGrid(DateTime month) {
  final first = weekStartOf(DateTime(month.year, month.month));
  final last = DateTime(month.year, month.month + 1, 0);
  final end = nextWeekStart(weekStartOf(last));
  return [for (var day = first; day.isBefore(end); day = _nextDay(day)) day];
}

DateTime _nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// The number of sessions on each local day, from the session [dates].
Map<DateTime, int> sessionsPerDay(Iterable<DateTime> dates) {
  final counts = <DateTime, int>{};
  for (final date in dates) {
    final day = localDay(date);
    counts[day] = (counts[day] ?? 0) + 1;
  }
  return counts;
}

/// Weekly target when there is no active plan, or the plan has no days.
const defaultWeeklyTarget = 3;

/// A week has seven days, so a longer plan cannot ask for more sessions.
const maxWeeklyTarget = 7;

/// Sessions per week that keep the streak: one for each day of the active
/// plan, with [planDays] null when there is no active plan.
int weeklyTarget(int? planDays) {
  if (planDays == null || planDays < 1) return defaultWeeklyTarget;
  return math.min(planDays, maxWeeklyTarget);
}

/// The consecutive weeks that reached the weekly target, and the sessions
/// of the current week.
class WeeklyStreak {
  const WeeklyStreak({required this.weeks, required this.thisWeek});

  /// Consecutive weeks, Monday to Sunday, up to the current week.
  final int weeks;

  /// Sessions in the current week.
  final int thisWeek;
}

/// The streak of the weeks with at least [target] sessions in [dates], up
/// to the week of [today]. The current week adds to the streak once it
/// reaches the target. Before that it does not break the streak, because
/// the week is not over.
WeeklyStreak weeklyStreak(
  Iterable<DateTime> dates, {
  required DateTime today,
  required int target,
}) {
  final perWeek = _sessionsPerWeek(dates);
  final currentWeek = weekStartOf(today);
  final thisWeek = perWeek[currentWeek] ?? 0;
  var weeks = thisWeek >= target ? 1 : 0;
  var week = previousWeekStart(currentWeek);
  while ((perWeek[week] ?? 0) >= target) {
    weeks++;
    week = previousWeekStart(week);
  }
  return WeeklyStreak(weeks: weeks, thisWeek: thisWeek);
}

Map<DateTime, int> _sessionsPerWeek(Iterable<DateTime> dates) {
  final counts = <DateTime, int>{};
  for (final date in dates) {
    final week = weekStartOf(date.toLocal());
    counts[week] = (counts[week] ?? 0) + 1;
  }
  return counts;
}
