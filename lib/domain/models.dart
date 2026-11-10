import '../data/database.dart';

class ExerciseTarget {
  const ExerciseTarget({
    this.sets,
    this.reps,
    this.durationSeconds,
    this.restSeconds,
    this.weightKg,
    this.notes = '',
  });

  final int? sets;
  final int? reps;
  final int? durationSeconds;
  final int? restSeconds;
  final double? weightKg;
  final String notes;
}

class PlanExerciseWithName {
  const PlanExerciseWithName({required this.target, required this.exercise});

  final PlanExercise target;
  final Exercise exercise;
}

class SessionExerciseWithSets {
  const SessionExerciseWithSets({
    required this.target,
    required this.exercise,
    required this.sets,
  });

  final SessionExercise target;
  final Exercise exercise;
  final List<SetLog> sets;
}

class SetSuggestion {
  const SetSuggestion({this.weightKg, this.reps, this.isProgression = false});

  final double? weightKg;
  final int? reps;

  /// True when the weight is one step above the last session, because that
  /// session reached the target reps in every set.
  final bool isProgression;
}

/// The sets of one exercise in the latest finished session that has them.
class LastPerformance {
  const LastPerformance({required this.date, required this.sets});

  final DateTime date;
  final List<SetLog> sets;
}

class SessionSummary {
  const SessionSummary({
    required this.session,
    required this.workSetCount,
    required this.volumeKg,
  });

  final WorkoutSession session;
  final int workSetCount;
  final double volumeKg;
}

class ProgressPoint {
  const ProgressPoint({
    required this.date,
    required this.maxWeightKg,
    required this.volumeKg,
    required this.workSets,
  });

  final DateTime date;
  final double maxWeightKg;
  final double volumeKg;
  final List<SetLog> workSets;
}

class TrackedExercise {
  const TrackedExercise({
    required this.exercise,
    required this.lastSet,
    required this.lastDate,
  });

  final Exercise exercise;
  final SetLog lastSet;
  final DateTime lastDate;
}
