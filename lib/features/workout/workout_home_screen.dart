import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../plans/plans_screen.dart';
import '../settings/settings_screen.dart';
import 'active_session_screen.dart';

enum _OpenSessionChoice { resume, closeAndStartNew }

/// `Allenamento` tab: the open session and the days of the active plan.
class WorkoutHomeScreen extends StatelessWidget {
  const WorkoutHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logo/logo-mark.png',
              width: 32,
              height: 32,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(l10n.appTitle, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.exercisesTitle,
            icon: const Icon(Icons.menu_book),
            onPressed: () => _push(context, const ExerciseLibraryScreen()),
          ),
          IconButton(
            tooltip: l10n.workoutPlansTooltip,
            icon: const Icon(Icons.list_alt),
            onPressed: () => _push(context, const PlansScreen()),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => _push(context, const SettingsScreen()),
          ),
        ],
      ),
      body: StreamBuilder<WorkoutSession?>(
        stream: scope.sessions.watchOpenSession(),
        builder: (context, open) => StreamBuilder<Plan?>(
          stream: scope.plans.watchActivePlan(),
          builder: (context, plan) => _body(context, open.data, plan),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WorkoutSession? open,
    AsyncSnapshot<Plan?> plan,
  ) {
    if (plan.connectionState == ConnectionState.waiting && !plan.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final activePlan = plan.data;
    if (activePlan == null) return _noActivePlan(context, open);
    return ListView(
      children: [
        if (open != null) _openSessionCard(context, open),
        ListTile(
          title: Text(
            activePlan.name,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (activePlan.notes.isNotEmpty)
          ExpansionTile(
            title: Text(context.l10n.workoutNotes),
            expandedAlignment: Alignment.centerLeft,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [Text(activePlan.notes)],
          ),
        _days(context, activePlan, open),
      ],
    );
  }

  Widget _noActivePlan(BuildContext context, WorkoutSession? open) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (open != null) _openSessionCard(context, open),
          Text(l10n.workoutNoActivePlan),
          TextButton(
            onPressed: () => _push(context, const PlansScreen()),
            child: Text(l10n.workoutGoToPlans),
          ),
        ],
      ),
    );
  }

  Widget _openSessionCard(BuildContext context, WorkoutSession open) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        title: Text(l10n.workoutInProgress),
        subtitle: Text(open.dayLabel),
        trailing: FilledButton(
          onPressed: () => _openSession(context, open.id),
          child: Text(l10n.workoutResume),
        ),
      ),
    );
  }

  Widget _days(BuildContext context, Plan plan, WorkoutSession? open) {
    return StreamBuilder<List<PlanDay>>(
      stream: AppScope.of(context).plans.watchDays(plan.id),
      builder: (context, days) => Column(
        children: [
          for (final day in days.data ?? const <PlanDay>[])
            _dayCard(context, day, open),
        ],
      ),
    );
  }

  Widget _dayCard(BuildContext context, PlanDay day, WorkoutSession? open) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        title: Text(
          day.focus.isEmpty
              ? day.name
              : l10n.workoutDayTitle(day.name, day.focus),
        ),
        subtitle: StreamBuilder(
          stream: AppScope.of(context).plans.watchDayExercises(day.id),
          builder: (context, exercises) => Text(
            l10n.workoutDayExerciseCount(exercises.data?.length ?? 0),
          ),
        ),
        trailing: FilledButton(
          onPressed: () => _startDay(context, day, open),
          child: Text(l10n.workoutStart),
        ),
      ),
    );
  }

  Future<void> _startDay(
    BuildContext context,
    PlanDay day,
    WorkoutSession? open,
  ) async {
    final sessions = AppScope.of(context).sessions;
    if (open != null) {
      final choice = await _askOpenSessionChoice(context);
      if (choice == null || !context.mounted) return;
      if (choice == _OpenSessionChoice.resume) {
        return _openSession(context, open.id);
      }
      await sessions.finishSessionAtLastSet(open.id);
    }
    final sessionId = await sessions.startSession(day.id);
    if (!context.mounted) return;
    await _openSession(context, sessionId);
  }

  Future<_OpenSessionChoice?> _askOpenSessionChoice(BuildContext context) {
    final l10n = context.l10n;
    return showModalActionSheet<_OpenSessionChoice>(
      context: context,
      title: l10n.workoutOpenSessionTitle,
      actions: [
        SheetAction(
          label: l10n.workoutResume,
          key: _OpenSessionChoice.resume,
        ),
        SheetAction(
          label: l10n.workoutCloseAndStartNew,
          key: _OpenSessionChoice.closeAndStartNew,
        ),
      ],
    );
  }

  Future<void> _openSession(BuildContext context, int sessionId) =>
      _push(context, ActiveSessionScreen(sessionId: sessionId));

  Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}
