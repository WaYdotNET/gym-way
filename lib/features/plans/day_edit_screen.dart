import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_thumbnail.dart';
import 'exercise_target_sheet.dart';

class DayEditScreen extends StatelessWidget {
  const DayEditScreen({super.key, required this.dayId, required this.title});

  final int dayId;
  final String title;

  @override
  Widget build(BuildContext context) {
    final plans = AppScope.of(context).plans;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showExerciseTargetSheet(context, dayId: dayId),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.plansAddExercise),
      ),
      body: StreamBuilder<List<PlanExerciseWithName>>(
        stream: plans.watchDayExercises(dayId),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <PlanExerciseWithName>[];
          return ReorderableListView(
            onReorderItem: (oldIndex, newIndex) =>
                _reorder(context, items, oldIndex, newIndex),
            children: [for (final item in items) _exerciseTile(context, item)],
          );
        },
      ),
    );
  }

  Widget _exerciseTile(BuildContext context, PlanExerciseWithName item) {
    final t = item.target;
    final target = formatTarget(
      sets: t.targetSets,
      reps: t.targetReps,
      durationSeconds: t.targetDurationSeconds,
    );
    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => AppScope.of(context).plans.deletePlanExercise(t.id),
      child: ListTile(
        leading: ExerciseThumbnail(item.exercise),
        title: Text(item.exercise.name),
        subtitle: Text(
          context.l10n.plansExerciseSubtitle(
            target,
            formatRest(t.restSeconds),
            formatWeight(t.targetWeightKg),
          ),
        ),
        onTap: () =>
            showExerciseTargetSheet(context, dayId: dayId, existing: item),
      ),
    );
  }

  Future<void> _reorder(
    BuildContext context,
    List<PlanExerciseWithName> items,
    int oldIndex,
    int newIndex,
  ) {
    final ids = [for (final item in items) item.target.id];
    ids.insert(newIndex, ids.removeAt(oldIndex));
    return AppScope.of(context).plans.reorderDayExercises(dayId, ids);
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showOkCancelAlertDialog(
      context: context,
      title: context.l10n.plansDeleteExerciseTitle,
      message: context.l10n.plansDeleteExerciseMessage,
      isDestructiveAction: true,
    );
    return result == OkCancelResult.ok;
  }
}
