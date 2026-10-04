import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import 'set_edit_sheet.dart';

int workSetCount(SessionExerciseWithSets item) =>
    item.sets.where((set) => !set.isWarmup).length;

/// Without a target set count, one work set completes the exercise.
bool isExerciseComplete(SessionExerciseWithSets item) {
  final targetSets = item.target.targetSets ?? 1;
  return workSetCount(item) >= targetSets;
}

/// Index of the exercise to do next, or -1 when all are complete.
int firstOpenExercise(List<SessionExerciseWithSets> exercises) =>
    exercises.indexWhere((e) => !isExerciseComplete(e));

/// `4x10 · rec 1' · scheda 30 kg`.
String exerciseTargetLine(BuildContext context, SessionExercise target) {
  return context.l10n.workoutTargetLine(
    formatTarget(
      sets: target.targetSets,
      reps: target.targetReps,
      durationSeconds: target.targetDurationSeconds,
    ),
    formatRest(target.restSeconds),
    formatWeight(target.targetWeightKg),
  );
}

/// The target line, plus the target notes on a new line.
String exerciseTargetText(BuildContext context, SessionExercise target) {
  final line = exerciseTargetLine(context, target);
  return target.notes.isEmpty ? line : '$line\n${target.notes}';
}

/// `done/target` work sets, with a check icon when the exercise is complete.
class ExerciseProgressBadge extends StatelessWidget {
  const ExerciseProgressBadge(this.item, {super.key});

  final SessionExerciseWithSets item;

  @override
  Widget build(BuildContext context) {
    final done = workSetCount(item);
    final targetSets = item.target.targetSets;
    final label = Text(targetSets == null ? '$done' : '$done/$targetSets');
    if (!isExerciseComplete(item)) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        label,
        const SizedBox(width: 4),
        Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
      ],
    );
  }
}

/// One logged set. A long press opens the edit and delete actions.
class SetLogTile extends StatelessWidget {
  const SetLogTile(this.set, {super.key});

  final SetLog set;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = set.durationSeconds;
    final text = duration == null
        ? l10n.workoutSetWeightRow(
            set.setNumber,
            formatWeight(set.weightKg),
            set.reps?.toString() ?? '—',
          )
        : l10n.workoutSetDurationRow(set.setNumber, duration ~/ 60);
    return ListTile(
      dense: true,
      leading: set.isWarmup ? Text(l10n.workoutWarmupShort) : null,
      title: Text(text),
      trailing: Text(DateFormat('HH:mm').format(set.completedAt)),
      onLongPress: () => showSetEditSheet(context, set),
    );
  }
}
