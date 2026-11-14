import 'dart:math';

import '../data/database.dart';

/// The sets of one exercise in one finished session.
typedef ExerciseSession = ({DateTime date, List<SetLog> sets});

/// The sets and reps that the progression rule asks for: `3×10`.
typedef RepGoal = ({int sets, int reps});

/// The weight one [weightStep] above [sets], when they are at least the
/// target sets of [target] (one without a target), all with one shared
/// weight, and each reached the target reps; else null.
///
/// This is the double progression rule. The set suggestion and the weight
/// trend both use it, so they always agree.
double? progressionWeight(
  SessionExercise target,
  List<SetLog> sets, {
  required double weightStep,
}) {
  final reps = target.targetReps;
  final weight = _sharedWeight(sets);
  if (reps == null || weight == null) return null;
  final enoughSets = sets.length >= _requiredSets(target);
  final allReached = sets.every((set) => (set.reps ?? 0) >= reps);
  if (!enoughSets || !allReached) return null;
  return weight + weightStep;
}

int _requiredSets(SessionExercise target) => target.targetSets ?? 1;

/// The weight of every set in [sets], or null when the sets have no weight
/// or more than one weight.
double? _sharedWeight(List<SetLog> sets) {
  final weight = sets.firstOrNull?.weightKg;
  final isShared = sets.every((set) => set.weightKg == weight);
  return isShared ? weight : null;
}

/// The latest session whose work weight went up from the session before.
class WeightIncrease {
  const WeightIncrease({
    required this.date,
    required this.fromKg,
    required this.toKg,
  });

  final DateTime date;
  final double fromKg;
  final double toKg;
}

/// What the progression rule says about the next session.
sealed class WeightReadiness {
  const WeightReadiness();
}

/// The latest session reached [goal]: the next weight is [nextKg].
final class ReadyToIncrease extends WeightReadiness {
  const ReadyToIncrease({required this.nextKg, required this.goal});

  final double nextKg;
  final RepGoal goal;
}

/// The latest session missed [goal]: keep the weight.
final class HoldWeight extends WeightReadiness {
  const HoldWeight({required this.goal});

  final RepGoal goal;
}

/// The latest [plateauSessions] or more sessions stayed at the current
/// weight and the latest one missed [goal]: go down to [deloadKg] and
/// climb again.
final class Plateau extends WeightReadiness {
  const Plateau({required this.deloadKg, required this.goal});

  final double deloadKg;
  final RepGoal goal;
}

/// The latest consecutive full workouts at one weight, each with a missed
/// rep target, that make a plateau. A workout with fewer sets than the
/// target does not count: it was cut short, not failed.
const plateauSessions = 3;

/// The share of the current weight that a plateau goes down to.
const _deloadRatio = 0.9;

/// No target reps, or no weight in the latest session.
final class UnknownReadiness extends WeightReadiness {
  const UnknownReadiness();
}

/// How the work weight of one exercise changed over its finished sessions.
class WeightTrend {
  const WeightTrend({
    required this.currentKg,
    required this.currentSince,
    required this.lastIncrease,
    required this.sessionsAtCurrent,
    required this.readiness,
  });

  /// The work weight of the latest session with a weight.
  final double currentKg;

  /// The date of the first of the [sessionsAtCurrent] sessions.
  final DateTime currentSince;

  /// Null when the work weight never went up.
  final WeightIncrease? lastIncrease;

  /// The latest consecutive sessions with [currentKg] as work weight.
  final int sessionsAtCurrent;

  final WeightReadiness readiness;
}

/// One finished session with a weight, as a row of the trend list.
class WeightEntry {
  const WeightEntry({
    required this.date,
    required this.workKg,
    required this.reps,
    required this.isIncrease,
  });

  final DateTime date;

  /// The heaviest set of the session.
  final double workKg;

  /// The reps of the sets, set by set.
  final List<int?> reps;

  /// True when [workKg] is above the work weight of the session before.
  final bool isIncrease;
}

typedef _WorkWeight = ({DateTime date, double kg, bool missedFull});

/// The trend of [sessions], oldest first, against [target]. The work weight
/// of a session is its heaviest set. Sessions without a weight do not count
/// for the weight, but the readiness looks at the latest session. Null when
/// no session has a weight.
WeightTrend? weightTrendOf(
  List<ExerciseSession> sessions, {
  required SessionExercise target,
  required double weightStep,
}) {
  final weights = _workWeights(sessions, target);
  if (weights.isEmpty) return null;
  final atCurrent = _atCurrentWeight(weights);
  final readiness = _readiness(target, sessions.last.sets, weightStep);
  return WeightTrend(
    currentKg: atCurrent.first.kg,
    currentSince: atCurrent.last.date,
    lastIncrease: _lastIncrease(weights),
    sessionsAtCurrent: atCurrent.length,
    readiness: _withPlateau(readiness, atCurrent, weightStep),
  );
}

/// One entry for each session of [sessions] with a weight, newest first.
/// [sessions] are oldest first, as for [weightTrendOf].
List<WeightEntry> weightHistoryOf(List<ExerciseSession> sessions) {
  final entries = <WeightEntry>[];
  double? previousKg;
  for (final session in sessions) {
    final kg = _maxWeight(session.sets);
    if (kg == null) continue;
    entries.add(_entry(session, kg, previousKg));
    previousKg = kg;
  }
  return entries.reversed.toList();
}

WeightEntry _entry(ExerciseSession session, double kg, double? previousKg) {
  return WeightEntry(
    date: session.date,
    workKg: kg,
    reps: [for (final set in session.sets) set.reps],
    isIncrease: previousKg != null && kg > previousKg,
  );
}

List<_WorkWeight> _workWeights(
  List<ExerciseSession> sessions,
  SessionExercise target,
) => [
  for (final session in sessions)
    if (_maxWeight(session.sets) case final kg?)
      (
        date: session.date,
        kg: kg,
        missedFull: _missedFullWorkout(session.sets, target),
      ),
];

/// True when [sets] has at least the target sets and one of them has fewer
/// reps than the target.
bool _missedFullWorkout(List<SetLog> sets, SessionExercise target) {
  final reps = target.targetReps;
  if (reps == null || sets.length < _requiredSets(target)) return false;
  return sets.any((set) => (set.reps ?? 0) < reps);
}

/// The latest consecutive [weights] at the latest weight, newest first.
List<_WorkWeight> _atCurrentWeight(List<_WorkWeight> weights) {
  final currentKg = weights.last.kg;
  return weights.reversed.takeWhile((w) => w.kg == currentKg).toList();
}

double? _maxWeight(List<SetLog> sets) {
  final weights = sets.map((set) => set.weightKg).nonNulls;
  return weights.isEmpty ? null : weights.reduce(max);
}

WeightIncrease? _lastIncrease(List<_WorkWeight> weights) {
  for (var i = weights.length - 1; i > 0; i--) {
    final before = weights[i - 1];
    final after = weights[i];
    if (after.kg > before.kg) {
      return WeightIncrease(
        date: after.date,
        fromKg: before.kg,
        toKg: after.kg,
      );
    }
  }
  return null;
}

WeightReadiness _readiness(
  SessionExercise target,
  List<SetLog> lastSets,
  double weightStep,
) {
  final reps = target.targetReps;
  if (reps == null || _maxWeight(lastSets) == null) {
    return const UnknownReadiness();
  }
  final goal = (sets: _requiredSets(target), reps: reps);
  final nextKg = progressionWeight(target, lastSets, weightStep: weightStep);
  if (nextKg != null) return ReadyToIncrease(nextKg: nextKg, goal: goal);
  return HoldWeight(goal: goal);
}

/// [readiness] as a [Plateau] when it holds the weight after
/// [plateauSessions] or more full workouts in [atCurrent] that missed the
/// reps, and a lighter weight exists; else [readiness] as is.
WeightReadiness _withPlateau(
  WeightReadiness readiness,
  List<_WorkWeight> atCurrent,
  double weightStep,
) {
  final missed = atCurrent.takeWhile((w) => w.missedFull).length;
  if (readiness is! HoldWeight || missed < plateauSessions) {
    return readiness;
  }
  final deloadKg = _deloadWeight(atCurrent.first.kg, weightStep);
  if (deloadKg == null) return readiness;
  return Plateau(deloadKg: deloadKg, goal: readiness.goal);
}

/// About 10% below [currentKg], rounded to the nearest multiple of
/// [weightStep]. When the rounding gives the current weight or more, one
/// grid step below the current weight. Every result is a multiple of
/// [weightStep], because machines and plates move in those steps. Null
/// when that weight is not above zero.
double? _deloadWeight(double currentKg, double weightStep) {
  final rounded = (currentKg * _deloadRatio / weightStep).round() * weightStep;
  final deloadKg = rounded < currentKg
      ? rounded
      : ((currentKg / weightStep).ceil() - 1) * weightStep;
  return deloadKg > 0 ? deloadKg : null;
}
