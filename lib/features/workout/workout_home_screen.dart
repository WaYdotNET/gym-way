import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/next_day.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../plans/plans_screen.dart';
import '../settings/settings_screen.dart';
import 'open_workout.dart';
import 'rest_countdown.dart';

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

  /// The whole card reopens the workout, not only `Riprendi`.
  Widget _openSessionCard(BuildContext context, WorkoutSession open) {
    final l10n = context.l10n;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: RestCountdown(
        builder: (context, rest, left) {
          final line = restLine(context, open, rest, left);
          return ListTile(
            title: Text(l10n.workoutInProgress),
            subtitle: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(open.dayLabel), ?line],
            ),
            isThreeLine: line != null,
            onTap: () => openWorkout(context, open.id),
            trailing: FilledButton(
              onPressed: () => openWorkout(context, open.id),
              child: Text(l10n.workoutResume),
            ),
          );
        },
      ),
    );
  }

  Widget _days(BuildContext context, Plan plan, WorkoutSession? open) {
    final scope = AppScope.of(context);
    return StreamBuilder<List<PlanDay>>(
      stream: scope.plans.watchDays(plan.id),
      builder: (context, days) => StreamBuilder<Map<int, DateTime>>(
        stream: scope.sessions.watchLastDayDates(plan.id),
        builder: (context, dates) => _dayCards(
          context,
          days.data ?? const [],
          dates.data ?? const {},
          open,
        ),
      ),
    );
  }

  Widget _dayCards(
    BuildContext context,
    List<PlanDay> days,
    Map<int, DateTime> lastDates,
    WorkoutSession? open,
  ) {
    final nextId = nextDayId(days, lastDates);
    return Column(
      children: [
        for (final day in days)
          _dayCard(
            context,
            day,
            open,
            lastDate: lastDates[day.id],
            isNext: day.id == nextId,
          ),
      ],
    );
  }

  Widget _dayCard(
    BuildContext context,
    PlanDay day,
    WorkoutSession? open, {
    required DateTime? lastDate,
    required bool isNext,
  }) {
    final l10n = context.l10n;
    final title = day.focus.isEmpty
        ? day.name
        : l10n.workoutDayTitle(day.name, day.focus);
    return Card(
      child: ListTile(
        title: isNext ? _nextDayTitle(context, title) : Text(title),
        subtitle: StreamBuilder(
          stream: AppScope.of(context).plans.watchDayExercises(day.id),
          builder: (context, exercises) => Text(
            _daySubtitle(context, exercises.data?.length ?? 0, lastDate),
          ),
        ),
        trailing: FilledButton(
          onPressed: () => _startDay(context, day, open),
          child: Text(l10n.workoutStart),
        ),
      ),
    );
  }

  Widget _nextDayTitle(BuildContext context, String title) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Flexible(child: Text(title)),
        const SizedBox(width: 8),
        Badge(
          label: Text(context.l10n.workoutNextDay),
          backgroundColor: colors.primary,
          textColor: colors.onPrimary,
        ),
      ],
    );
  }

  /// `9 esercizi · ultima: lun 29 set`.
  String _daySubtitle(BuildContext context, int count, DateTime? lastDate) {
    final l10n = context.l10n;
    if (lastDate == null) return l10n.workoutDayExerciseCount(count);
    final date = DateFormat('EEE d MMM').format(lastDate);
    return l10n.workoutDayExerciseCountLast(count, date);
  }

  Future<void> _startDay(
    BuildContext context,
    PlanDay day,
    WorkoutSession? open,
  ) async {
    final scope = AppScope.of(context);
    if (open != null) {
      final choice = await _askOpenSessionChoice(context);
      if (choice == null || !context.mounted) return;
      if (choice == _OpenSessionChoice.resume) {
        return openWorkout(context, open.id);
      }
      await scope.sessions.finishSessionAtLastSet(open.id);
      scope.restTimer.clearSession(open.id);
    }
    final sessionId = await scope.sessions.startSession(day.id);
    if (!context.mounted) return;
    await openWorkout(context, sessionId);
  }

  Future<_OpenSessionChoice?> _askOpenSessionChoice(BuildContext context) {
    final l10n = context.l10n;
    return showModalActionSheet<_OpenSessionChoice>(
      context: context,
      title: l10n.workoutOpenSessionTitle,
      actions: [
        SheetAction(label: l10n.workoutResume, key: _OpenSessionChoice.resume),
        SheetAction(
          label: l10n.workoutCloseAndStartNew,
          key: _OpenSessionChoice.closeAndStartNew,
        ),
      ],
    );
  }

  Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));
}
