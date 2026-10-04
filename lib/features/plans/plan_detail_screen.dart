import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import 'day_dialog.dart';
import 'day_edit_screen.dart';

class PlanDetailScreen extends StatelessWidget {
  const PlanDetailScreen({super.key, required this.planId});

  final int planId;

  @override
  Widget build(BuildContext context) {
    final plans = AppScope.of(context).plans;
    return StreamBuilder<Plan?>(
      stream: plans.watchPlan(planId),
      builder: (context, snapshot) {
        final plan = snapshot.data;
        if (plan == null) return Scaffold(appBar: AppBar());
        return _buildPlan(context, plan);
      },
    );
  }

  Widget _buildPlan(BuildContext context, Plan plan) {
    final plans = AppScope.of(context).plans;
    return Scaffold(
      appBar: AppBar(
        title: Text(plan.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _editPlan(context, plan),
          ),
        ],
      ),
      body: StreamBuilder<List<PlanDay>>(
        stream: plans.watchDays(plan.id),
        builder: (context, snapshot) {
          final days = snapshot.data ?? const <PlanDay>[];
          return ReorderableListView(
            buildDefaultDragHandles: false,
            header: plan.isActive ? null : _setActiveButton(context, plan),
            onReorderItem: (oldIndex, newIndex) =>
                _reorder(context, days, oldIndex, newIndex),
            children: [
              for (final (index, day) in days.indexed)
                _dayTile(context, day, index),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDay(context, plan.id),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.plansAddDay),
      ),
    );
  }

  Widget _setActiveButton(BuildContext context, Plan plan) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: FilledButton(
        onPressed: () => AppScope.of(context).plans.setActivePlan(plan.id),
        child: Text(context.l10n.plansSetActive),
      ),
    );
  }

  /// The drag starts only from the handle, so a long press on the row
  /// still renames the day.
  Widget _dayTile(BuildContext context, PlanDay day, int index) {
    final plans = AppScope.of(context).plans;
    return Dismissible(
      key: ValueKey(day.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
      ),
      confirmDismiss: (_) => _confirmDeleteDay(context),
      onDismissed: (_) => plans.deleteDay(day.id),
      child: StreamBuilder<List<PlanExerciseWithName>>(
        stream: plans.watchDayExercises(day.id),
        builder: (context, snapshot) => ListTile(
          leading: ReorderableDragStartListener(
            index: index,
            child: Tooltip(
              message: context.l10n.plansDragDay,
              child: const Icon(Icons.drag_handle),
            ),
          ),
          title: Text(dayTitle(day)),
          subtitle: Text(
            context.l10n.plansExerciseCount(snapshot.data?.length ?? 0),
          ),
          trailing: _dayMenu(context, day),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DayEditScreen(dayId: day.id),
            ),
          ),
          onLongPress: () => renameDay(context, day),
        ),
      ),
    );
  }

  Future<void> _reorder(
    BuildContext context,
    List<PlanDay> days,
    int oldIndex,
    int newIndex,
  ) {
    final ids = [for (final day in days) day.id];
    ids.insert(newIndex, ids.removeAt(oldIndex));
    return AppScope.of(context).plans.reorderDays(planId, ids);
  }

  Widget _dayMenu(BuildContext context, PlanDay day) {
    final l10n = context.l10n;
    return PopupMenuButton<_DayAction>(
      icon: const Icon(Icons.more_vert),
      tooltip: l10n.plansDayOptions,
      onSelected: (action) => switch (action) {
        _DayAction.rename => renameDay(context, day),
        _DayAction.delete => _deleteDay(context, day),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _DayAction.rename,
          child: Text(l10n.plansRenameDay),
        ),
        PopupMenuItem(
          value: _DayAction.delete,
          child: Text(l10n.plansDeleteDay),
        ),
      ],
    );
  }

  Future<void> _deleteDay(BuildContext context, PlanDay day) async {
    final plans = AppScope.of(context).plans;
    if (!await _confirmDeleteDay(context)) return;
    await plans.deleteDay(day.id);
  }

  Future<bool> _confirmDeleteDay(BuildContext context) async {
    final result = await showOkCancelAlertDialog(
      context: context,
      title: context.l10n.plansDeleteDayTitle,
      message: context.l10n.plansDeleteDayMessage,
      isDestructiveAction: true,
    );
    return result == OkCancelResult.ok;
  }

  Future<void> _editPlan(BuildContext context, Plan plan) async {
    final plans = AppScope.of(context).plans;
    final values = await showTextInputDialog(
      context: context,
      title: context.l10n.plansEditTitle,
      textFields: [
        DialogTextField(
          hintText: context.l10n.plansName,
          initialText: plan.name,
          validator: (v) => _required(context, v),
        ),
        DialogTextField(
          hintText: context.l10n.plansNotes,
          initialText: plan.notes,
          maxLines: 5,
        ),
      ],
    );
    if (values == null) return;
    await plans.updatePlan(
      plan.copyWith(name: values[0].trim(), notes: values[1].trim()),
    );
  }

  Future<void> _addDay(BuildContext context, int planId) async {
    final plans = AppScope.of(context).plans;
    final days = await plans.watchDays(planId).first;
    if (!context.mounted) return;
    final values = await showDayDialog(
      context,
      name: context.l10n.plansDefaultDayName(days.length + 1),
    );
    if (values == null) return;
    await plans.addDay(planId, name: values[0], focus: values[1]);
  }

  static String? _required(BuildContext context, String? value) =>
      (value ?? '').trim().isEmpty ? context.l10n.plansRequired : null;
}

enum _DayAction { rename, delete }
