import 'dart:math' as math;

import '../data/database.dart';
import 'models.dart';
import 'stats.dart';

/// The totals of one workout, for the card at the top of its detail.
class WorkoutSummary {
  const WorkoutSummary({
    required this.duration,
    required this.workSetCount,
    required this.volumeKg,
    required this.exercisesDone,
    required this.exercisesTotal,
  });

  /// From the start to the end of the workout. Null while it is open.
  final Duration? duration;

  final int workSetCount;

  /// Sum of weight × reps. Zero when no set has both.
  final double volumeKg;

  /// The exercise slots with at least one set.
  final int exercisesDone;

  /// The exercise slots of the workout. A swapped exercise and the planned
  /// exercise that it stands in for are one slot.
  final int exercisesTotal;
}

/// The totals of [session] from its [exercises] and their sets.
WorkoutSummary summarizeWorkout(
  WorkoutSession session,
  List<SessionExerciseWithSets> exercises,
) {
  final sets = [for (final item in exercises) ...item.sets];
  final slots = _slotsDone(exercises);
  return WorkoutSummary(
    duration: session.finishedAt?.difference(session.startedAt),
    workSetCount: sets.length,
    volumeKg: volumeKgOf(sets),
    exercisesDone: slots.values.where((done) => done).length,
    exercisesTotal: slots.length,
  );
}

/// Done state per exercise slot, keyed by the planned exercise id.
Map<int, bool> _slotsDone(List<SessionExerciseWithSets> exercises) {
  final slots = <int, bool>{};
  for (final item in exercises) {
    final key = item.target.replacesExerciseId ?? item.target.exerciseId;
    slots[key] = (slots[key] ?? false) || item.sets.isNotEmpty;
  }
  return slots;
}

/// Sum of weight × reps of [sets]. A timed set, or a set without a weight
/// or reps, adds nothing.
double volumeKgOf(Iterable<SetLog> sets) {
  var volume = 0.0;
  for (final set in sets) {
    if (set.durationSeconds != null) continue;
    volume += (set.weightKg ?? 0) * (set.reps ?? 0);
  }
  return volume;
}

/// Whole minutes of [duration]: `48 min`, or `1 h 05 min` from one hour.
String formatWorkoutDuration(Duration duration) {
  final minutes = duration.inMinutes;
  if (minutes < 60) return '$minutes min';
  final rest = (minutes % 60).toString().padLeft(2, '0');
  return '${minutes ~/ 60} h $rest min';
}

/// One session of one exercise as a progress point, with its heaviest
/// weight and its volume.
ProgressPoint progressPointOf(DateTime date, List<SetLog> sets) {
  final weights = [for (final set in sets) set.weightKg ?? 0];
  return ProgressPoint(
    date: date,
    maxWeightKg: weights.fold(0, math.max),
    volumeKg: volumeKgOf(sets),
    workSets: sets,
  );
}

/// The sets of one exercise in a workout, and its sets in every finished
/// workout before it, oldest first.
class ExerciseComparison {
  const ExerciseComparison({
    required this.exercise,
    required this.today,
    required this.earlier,
  });

  final Exercise exercise;
  final ProgressPoint today;
  final List<ProgressPoint> earlier;
}

enum DayRecordKind { maxWeight, oneRepMax, volume }

/// A best of one exercise that a workout beats.
class DayRecord {
  const DayRecord({
    required this.kind,
    required this.exerciseName,
    required this.valueKg,
  });

  final DayRecordKind kind;
  final String exerciseName;

  /// The new best: the weight, the estimated 1RM rounded to 0.5 kg, or the
  /// volume of the exercise in the workout.
  final double valueKg;
}

/// The most record lines that the workout detail shows.
const maxDayRecords = 5;

/// The records that the workout beats, at most [maxDayRecords]: heavier
/// weights first, then estimated 1RMs, then volumes, each in the order of
/// [comparisons]. Null when no exercise has an earlier weight × reps set
/// to compare with, so the first workout of every exercise has no line.
List<DayRecord>? recordsOfTheDay(List<ExerciseComparison> comparisons) {
  final records = <DayRecord>[];
  var compared = false;
  for (final comparison in comparisons) {
    final before = exerciseRecords(comparison.earlier);
    if (before == null) continue;
    compared = true;
    records.addAll(_recordsBeating(comparison, before));
  }
  if (!compared) return null;
  records.sort((a, b) => a.kind.index.compareTo(b.kind.index));
  return records.take(maxDayRecords).toList();
}

/// The records of [comparison] today that beat [before].
List<DayRecord> _recordsBeating(
  ExerciseComparison comparison,
  ExerciseRecords before,
) {
  final today = exerciseRecords([comparison.today]);
  if (today == null) return const [];
  final name = comparison.exercise.name;
  final heavier = _heavierRecord(name, today, before);
  return [
    ?heavier,
    if (heavier == null) ?_oneRepMaxRecord(name, today, before),
    ?_volumeRecord(comparison),
  ];
}

DayRecord? _heavierRecord(
  String name,
  ExerciseRecords today,
  ExerciseRecords before,
) {
  if (today.maxWeightKg <= before.maxWeightKg) return null;
  return DayRecord(
    kind: DayRecordKind.maxWeight,
    exerciseName: name,
    valueKg: today.maxWeightKg,
  );
}

/// Compares the rounded estimates, so a record never shows the same value
/// as the old best.
DayRecord? _oneRepMaxRecord(
  String name,
  ExerciseRecords today,
  ExerciseRecords before,
) {
  final estimate = roundToHalfKg(today.oneRepMaxKg);
  if (estimate <= roundToHalfKg(before.oneRepMaxKg)) return null;
  return DayRecord(
    kind: DayRecordKind.oneRepMax,
    exerciseName: name,
    valueKg: estimate,
  );
}

DayRecord? _volumeRecord(ExerciseComparison comparison) {
  final volume = comparison.today.volumeKg;
  final best = comparison.earlier.map((p) => p.volumeKg).fold(0.0, math.max);
  if (volume <= best) return null;
  return DayRecord(
    kind: DayRecordKind.volume,
    exerciseName: comparison.exercise.name,
    valueKg: volume,
  );
}
