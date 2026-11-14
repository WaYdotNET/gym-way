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

/// The latest session missed [goal]: [lastReps] are its reps, set by set.
final class HoldWeight extends WeightReadiness {
  const HoldWeight({required this.goal, required this.lastReps});

  final RepGoal goal;
  final List<int?> lastReps;
}

/// No target reps, or no weight in the latest session.
final class UnknownReadiness extends WeightReadiness {
  const UnknownReadiness();
}

/// How the work weight of one exercise changed over its finished sessions.
class WeightTrend {
  const WeightTrend({
    required this.currentKg,
    required this.lastIncrease,
    required this.sessionsAtCurrent,
    required this.readiness,
  });

  /// The work weight of the latest session with a weight.
  final double currentKg;

  /// Null when the work weight never went up.
  final WeightIncrease? lastIncrease;

  /// The latest consecutive sessions with [currentKg] as work weight.
  final int sessionsAtCurrent;

  final WeightReadiness readiness;
}

typedef _WorkWeight = ({DateTime date, double kg});

/// The trend of [sessions], oldest first, against [target]. The work weight
/// of a session is its heaviest set. Sessions without a weight do not count
/// for the weight, but the readiness looks at the latest session. Null when
/// no session has a weight.
WeightTrend? weightTrendOf(
  List<ExerciseSession> sessions, {
  required SessionExercise target,
  required double weightStep,
}) {
  final weights = _workWeights(sessions);
  if (weights.isEmpty) return null;
  final currentKg = weights.last.kg;
  return WeightTrend(
    currentKg: currentKg,
    lastIncrease: _lastIncrease(weights),
    sessionsAtCurrent: weights.reversed
        .takeWhile((w) => w.kg == currentKg)
        .length,
    readiness: _readiness(target, sessions.last.sets, weightStep),
  );
}

List<_WorkWeight> _workWeights(List<ExerciseSession> sessions) => [
  for (final session in sessions)
    if (_maxWeight(session.sets) case final kg?) (date: session.date, kg: kg),
];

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
  return HoldWeight(
    goal: goal,
    lastReps: [for (final set in lastSets) set.reps],
  );
}
