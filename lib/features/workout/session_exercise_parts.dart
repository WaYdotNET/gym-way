import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/set_progress_indicator.dart';
import 'set_details_sheet.dart';
import 'set_edit_sheet.dart';

int workSetCount(SessionExerciseWithSets item) => item.sets.length;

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

/// The set progress of [item], in the compact form for grid cards.
SetProgressIndicator exerciseProgress(
  SessionExerciseWithSets item, {
  bool compact = false,
}) {
  return SetProgressIndicator(
    done: workSetCount(item),
    target: item.target.targetSets,
    compact: compact,
  );
}

/// `3/9 completati` with a bar, at the top of the list and of the grid.
class SessionProgressHeader extends StatelessWidget {
  const SessionProgressHeader(this.exercises, {super.key});

  final List<SessionExerciseWithSets> exercises;

  @override
  Widget build(BuildContext context) {
    final total = exercises.length;
    final done = exercises.where(isExerciseComplete).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.workoutExercisesCompleted(done, total),
            style: Theme.of(context).textTheme.labelLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

/// One logged set, with its RPE and its note when present. A tap or a long
/// press opens the edit and delete actions.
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
    final note = set.note;
    return ListTile(
      dense: true,
      title: Text(withRpe(l10n, text, set)),
      subtitle: note == null
          ? null
          : Text(note, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(DateFormat('HH:mm').format(set.completedAt)),
      onTap: () => showSetEditSheet(context, set),
      onLongPress: () => showSetEditSheet(context, set),
    );
  }
}
