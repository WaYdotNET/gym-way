import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import 'plan_detail_screen.dart';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plans = AppScope.of(context).plans;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.plansTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createPlan(context),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.plansNew),
      ),
      body: StreamBuilder<List<Plan>>(
        stream: plans.watchPlans(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Plan>[];
          return ListView(
            children: [for (final plan in items) _planTile(context, plan)],
          );
        },
      ),
    );
  }

  Widget _planTile(BuildContext context, Plan plan) {
    return Dismissible(
      key: ValueKey(plan.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => AppScope.of(context).plans.deletePlan(plan.id),
      child: ListTile(
        leading: plan.isActive ? const Icon(Icons.star) : null,
        title: Text(plan.name),
        subtitle: plan.isActive ? Text(context.l10n.plansActive) : null,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlanDetailScreen(planId: plan.id),
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showOkCancelAlertDialog(
      context: context,
      title: context.l10n.plansDeleteTitle,
      message: context.l10n.plansDeleteMessage,
      isDestructiveAction: true,
    );
    return result == OkCancelResult.ok;
  }

  Future<void> _createPlan(BuildContext context) async {
    final plans = AppScope.of(context).plans;
    final values = await showTextInputDialog(
      context: context,
      title: context.l10n.plansNew,
      textFields: [
        DialogTextField(
          hintText: context.l10n.plansName,
          validator: (v) =>
              (v ?? '').trim().isEmpty ? context.l10n.plansRequired : null,
        ),
      ],
    );
    if (values == null) return;
    await plans.createPlan(values.first.trim());
  }
}
