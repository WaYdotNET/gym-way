import '../data/database.dart';

/// The sets of one exercise in one finished session.
typedef ExerciseSession = ({DateTime date, List<SetLog> sets});

/// The sets of the last finished session of one exercise, with the top set
/// weight of the latest session with a weight before it.
typedef RecentHistory = ({List<SetLog> lastSets, double? previousTopKg});

/// The history of an exercise without finished sessions.
const RecentHistory emptyHistory = (lastSets: <SetLog>[], previousTopKg: null);

/// The top set of [sets]: the set with the lowest set number that has a
/// weight. With the reverse pyramid it is the heaviest set, and the
/// progression rule looks only at it. Null when no set has a weight.
SetLog? topSetOf(List<SetLog> sets) {
  final weighted = sets.where((set) => set.weightKg != null);
  if (weighted.isEmpty) return null;
  return weighted.reduce((a, b) => b.setNumber < a.setNumber ? b : a);
}

/// The weight one [weightStep] above the top set of [sets], when that set
/// reached the target reps of [target] and the weight did not just go up;
/// else null.
///
/// This is the reverse pyramid rule. [previousTopKg] is the top set weight
/// of the session before [sets]: when [sets] is already heavier, the next
/// session confirms that weight instead of adding one more step. The set
/// suggestion and the weight trend both use this rule, so they always
/// agree.
double? progressionWeight(
  SessionExercise target,
  List<SetLog> sets, {
  required double weightStep,
  double? previousTopKg,
}) {
  final top = topSetOf(sets);
  final reps = target.targetReps;
  if (top == null || reps == null || !_reached(top, reps)) return null;
  if (justIncreased(top.weightKg!, previousTopKg)) return null;
  return top.weightKg! + weightStep;
}

/// True when [topKg] is above [previousTopKg], the top set weight of the
/// session before. Null [previousTopKg] means no earlier session.
bool justIncreased(double topKg, double? previousTopKg) =>
    previousTopKg != null && topKg > previousTopKg;

bool _reached(SetLog set, int targetReps) => (set.reps ?? 0) >= targetReps;

/// The weight of the next work set with the reverse pyramid.
///
/// After a [previous] set of this session: its weight, one [weightStep]
/// lower when it missed the target reps. For the first set: the
/// [progressionWeight] of [history], the sets of the last session, or its
/// top set weight. [previousTopKg] is the top set weight of the session
/// before [history]. Without history: the plan weight of [target].
double? nextSetWeight(
  SessionExercise target, {
  required List<SetLog> history,
  required SetLog? previous,
  required double weightStep,
  double? previousTopKg,
}) {
  if (previous != null) return _afterSet(target, previous, weightStep);
  final top = topSetOf(history) ?? history.firstOrNull;
  if (top == null) return target.targetWeightKg;
  return progressionWeight(
        target,
        history,
        weightStep: weightStep,
        previousTopKg: previousTopKg,
      ) ??
      top.weightKg;
}

/// The weight of [previous], one [weightStep] lower when it missed the
/// target reps and the result stays above zero.
double? _afterSet(SessionExercise target, SetLog previous, double weightStep) {
  final weight = previous.weightKg;
  final targetReps = target.targetReps;
  final missed = targetReps != null && !_reached(previous, targetReps);
  if (weight == null || !missed) return weight;
  final lower = weight - weightStep;
  return lower > 0 ? lower : weight;
}

/// The latest session whose top set weight went up from the session before.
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

/// What the progression rule says about the first set of the next session.
sealed class WeightReadiness {
  const WeightReadiness();
}

/// The latest top set, [topKg] × [topReps], reached the target reps: the
/// next top set weight is [nextKg].
final class ReadyToIncrease extends WeightReadiness {
  const ReadyToIncrease({
    required this.nextKg,
    required this.topKg,
    required this.topReps,
  });

  final double nextKg;
  final double topKg;
  final int topReps;
}

/// The latest top set, [topKg] × [topReps], reached the target reps at a
/// weight that just went up: confirm [topKg] before one more step.
final class ConsolidateWeight extends WeightReadiness {
  const ConsolidateWeight({required this.topKg, required this.topReps});

  final double topKg;
  final int topReps;
}

/// The latest top set, [topKg] × [topReps], missed [targetReps]: keep the
/// weight.
final class HoldWeight extends WeightReadiness {
  const HoldWeight({
    required this.topKg,
    required this.topReps,
    required this.targetReps,
  });

  final double topKg;
  final int topReps;
  final int targetReps;
}

/// The top set missed [targetReps] in the latest [workouts] consecutive
/// workouts at [topKg], and [workouts] is at least [stallWorkouts]: keep
/// the weight and look at recovery and technique.
final class Stalled extends WeightReadiness {
  const Stalled({
    required this.topKg,
    required this.workouts,
    required this.targetReps,
  });

  final double topKg;
  final int workouts;
  final int targetReps;
}

/// The consecutive workouts at one top set weight, each with a missed rep
/// target, that make a stall.
const stallWorkouts = 3;

/// No target reps, or no weight in the latest session.
final class UnknownReadiness extends WeightReadiness {
  const UnknownReadiness();
}

/// How the top set weight of one exercise changed over its finished
/// sessions.
class WeightTrend {
  const WeightTrend({
    required this.currentKg,
    required this.currentSince,
    required this.lastIncrease,
    required this.sessionsAtCurrent,
    required this.readiness,
  });

  /// The top set weight of the latest session with a weight.
  final double currentKg;

  /// The date of the first of the [sessionsAtCurrent] sessions.
  final DateTime currentSince;

  /// Null when the top set weight never went up.
  final WeightIncrease? lastIncrease;

  /// The latest consecutive sessions with [currentKg] as top set weight.
  final int sessionsAtCurrent;

  final WeightReadiness readiness;
}

/// One finished session with a weight, as a row of the trend list.
class WeightEntry {
  const WeightEntry({
    required this.date,
    required this.topSet,
    required this.otherSets,
    required this.isIncrease,
  });

  final DateTime date;

  /// The first set with a weight.
  final SetLog topSet;

  /// The sets without [topSet], in set order.
  final List<SetLog> otherSets;

  /// True when the top set weight is above the one of the session before.
  final bool isIncrease;

  double get topKg => topSet.weightKg!;
}

typedef _TopWeight = ({DateTime date, double kg, bool missed});

/// The trend of [sessions], oldest first, against [target]. Sessions
/// without a weight do not count for the weight, but the readiness looks
/// at the latest session. Null when no session has a weight.
WeightTrend? weightTrendOf(
  List<ExerciseSession> sessions, {
  required SessionExercise target,
  required double weightStep,
}) {
  final weights = _topWeights(sessions, target);
  if (weights.isEmpty) return null;
  final atCurrent = _atCurrentWeight(weights);
  final readiness = _readiness(
    target,
    sessions.last.sets,
    _previousTopKg(weights),
    weightStep,
  );
  return WeightTrend(
    currentKg: atCurrent.first.kg,
    currentSince: atCurrent.last.date,
    lastIncrease: _lastIncrease(weights),
    sessionsAtCurrent: atCurrent.length,
    readiness: _withStall(readiness, atCurrent),
  );
}

/// One entry for each session of [sessions] with a weight, newest first.
/// [sessions] are oldest first, as for [weightTrendOf].
List<WeightEntry> weightHistoryOf(List<ExerciseSession> sessions) {
  final entries = <WeightEntry>[];
  double? previousKg;
  for (final session in sessions) {
    final top = topSetOf(session.sets);
    if (top == null) continue;
    entries.add(_entry(session, top, previousKg));
    previousKg = top.weightKg;
  }
  return entries.reversed.toList();
}

WeightEntry _entry(ExerciseSession session, SetLog top, double? previousKg) {
  return WeightEntry(
    date: session.date,
    topSet: top,
    otherSets: [
      for (final set in session.sets)
        if (!identical(set, top)) set,
    ],
    isIncrease: previousKg != null && top.weightKg! > previousKg,
  );
}

List<_TopWeight> _topWeights(
  List<ExerciseSession> sessions,
  SessionExercise target,
) => [
  for (final session in sessions)
    if (topSetOf(session.sets) case final top?)
      (
        date: session.date,
        kg: top.weightKg!,
        missed: _missedTarget(top, target),
      ),
];

/// True when [target] has target reps and [top] did not reach them.
bool _missedTarget(SetLog top, SessionExercise target) {
  final reps = target.targetReps;
  return reps != null && !_reached(top, reps);
}

/// The latest consecutive [weights] at the latest weight, newest first.
List<_TopWeight> _atCurrentWeight(List<_TopWeight> weights) {
  final currentKg = weights.last.kg;
  return weights.reversed.takeWhile((w) => w.kg == currentKg).toList();
}

WeightIncrease? _lastIncrease(List<_TopWeight> weights) {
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

/// The top set weight of the session before the latest one of [weights],
/// oldest first. Null with only one session with a weight.
double? _previousTopKg(List<_TopWeight> weights) =>
    weights.length < 2 ? null : weights[weights.length - 2].kg;

/// What the top set of [lastSets] says about the next session, against
/// [previousTopKg], the top set weight of the session before.
WeightReadiness _readiness(
  SessionExercise target,
  List<SetLog> lastSets,
  double? previousTopKg,
  double weightStep,
) {
  final targetReps = target.targetReps;
  final top = topSetOf(lastSets);
  if (targetReps == null || top == null) return const UnknownReadiness();
  final topKg = top.weightKg!;
  final topReps = top.reps ?? 0;
  if (!_reached(top, targetReps)) {
    return HoldWeight(topKg: topKg, topReps: topReps, targetReps: targetReps);
  }
  if (justIncreased(topKg, previousTopKg)) {
    return ConsolidateWeight(topKg: topKg, topReps: topReps);
  }
  return ReadyToIncrease(
    nextKg: topKg + weightStep,
    topKg: topKg,
    topReps: topReps,
  );
}

/// [readiness] as [Stalled] when it holds the weight and the top set
/// missed the reps in [stallWorkouts] or more of the latest workouts in
/// [atCurrent]; else [readiness] as is.
WeightReadiness _withStall(
  WeightReadiness readiness,
  List<_TopWeight> atCurrent,
) {
  final missed = atCurrent.takeWhile((w) => w.missed).length;
  if (readiness is! HoldWeight || missed < stallWorkouts) return readiness;
  return Stalled(
    topKg: readiness.topKg,
    workouts: missed,
    targetReps: readiness.targetReps,
  );
}
