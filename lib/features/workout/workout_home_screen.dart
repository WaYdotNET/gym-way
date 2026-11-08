import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/models.dart';
import '../../domain/next_day.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../history/history_screen.dart';
import '../history/session_detail_screen.dart';
import '../plans/plans_screen.dart';
import '../settings/settings_screen.dart';
import 'open_workout.dart';
import 'rest_countdown.dart';

enum _OpenSessionChoice { resume, closeAndStartNew }

/// How many finished workouts the home shows before `Vedi tutto`.
const _recentWorkoutCount = 3;

/// `Allenamento` tab: the active plan, the next day or the open session
/// with its CTA, the other days, and the latest finished workouts.
class WorkoutHomeScreen extends StatelessWidget {
  const WorkoutHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: _appBar(context),
      body: StreamBuilder<WorkoutSession?>(
        stream: scope.sessions.watchOpenSession(),
        builder: (context, open) => StreamBuilder<Plan?>(
          stream: scope.plans.watchActivePlan(),
          builder: (context, plan) => _body(context, open.data, plan),
        ),
      ),
    );
  }

  AppBar _appBar(BuildContext context) {
    final l10n = context.l10n;
    return AppBar(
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
          Flexible(child: Text(l10n.appTitle, overflow: TextOverflow.ellipsis)),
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
    final scope = AppScope.of(context);
    return StreamBuilder<List<PlanDay>>(
      stream: scope.plans.watchDays(activePlan.id),
      builder: (context, days) => StreamBuilder<Map<int, DateTime>>(
        stream: scope.sessions.watchLastDayDates(activePlan.id),
        builder: (context, dates) => _content(
          context,
          open,
          activePlan,
          days.data ?? const [],
          dates.data ?? const {},
        ),
      ),
    );
  }

  Widget _noActivePlan(BuildContext context, WorkoutSession? open) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (open != null) ...[
          _sectionTitle(context, l10n.workoutInProgress),
          _openSessionCard(context, open),
          const SizedBox(height: 24),
        ],
        Center(child: Text(l10n.workoutNoActivePlan)),
        Center(
          child: TextButton(
            onPressed: () => _push(context, const PlansScreen()),
            child: Text(l10n.workoutGoToPlans),
          ),
        ),
        const SizedBox(height: 16),
        _RecentWorkouts(onSeeAll: () => _push(context, const HistoryScreen())),
      ],
    );
  }

  /// While a session is open its card takes the place of the next day, so
  /// `Riprendi` is the one primary action; every day stays startable below.
  Widget _content(
    BuildContext context,
    WorkoutSession? open,
    Plan plan,
    List<PlanDay> days,
    Map<int, DateTime> lastDates,
  ) {
    final l10n = context.l10n;
    final nextId = nextDayId(days, lastDates);
    final next = open == null && nextId != null
        ? days.firstWhere((d) => d.id == nextId)
        : null;
    final otherDays = [
      for (final day in days)
        if (day.id != next?.id) day,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _sectionTitle(context, l10n.homeActivePlan),
        _planCard(context, plan, days.length),
        if (plan.notes.isNotEmpty) _planNotes(context, plan),
        const SizedBox(height: 16),
        if (open != null) ...[
          _sectionTitle(context, l10n.workoutInProgress),
          _openSessionCard(context, open),
        ],
        if (next != null) ...[
          _sectionTitle(context, l10n.homeNextWorkout),
          _nextDayCard(context, next, lastDate: lastDates[next.id]),
        ],
        if (otherDays.isNotEmpty) ...[
          const SizedBox(height: 16),
          _sectionTitle(context, l10n.homeOtherDays),
          for (final day in otherDays)
            _dayCard(
              context,
              day,
              open,
              lastDate: lastDates[day.id],
              isNext: day.id == nextId,
            ),
        ],
        const SizedBox(height: 16),
        _RecentWorkouts(onSeeAll: () => _push(context, const HistoryScreen())),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  /// A tap opens the plans, where the plan is edited or changed.
  Widget _planCard(BuildContext context, Plan plan, int dayCount) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primary,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        textColor: colors.onPrimary,
        iconColor: colors.onPrimary,
        leading: const Icon(Icons.layers_outlined),
        title: Text(
          plan.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(context.l10n.homePlanDayCount(dayCount)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _push(context, const PlansScreen()),
      ),
    );
  }

  Widget _planNotes(BuildContext context, Plan plan) {
    return ExpansionTile(
      title: Text(context.l10n.workoutNotes),
      tilePadding: EdgeInsets.zero,
      expandedAlignment: Alignment.centerLeft,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [Text(plan.notes)],
    );
  }

  /// The whole card reopens the workout, not only `Riprendi`.
  Widget _openSessionCard(BuildContext context, WorkoutSession open) {
    final l10n = context.l10n;
    return _HeroCard(
      icon: Icons.fitness_center,
      title: open.dayLabel,
      subtitle: Text(
        l10n.workoutStartedAt(DateFormat('HH:mm').format(open.startedAt)),
      ),
      info: RestCountdown(
        builder: (context, rest, left) =>
            restLine(context, open, rest, left) ?? const SizedBox.shrink(),
      ),
      cta: FilledButton.icon(
        onPressed: () => openWorkout(context, open.id),
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.workoutResume),
      ),
      onTap: () => openWorkout(context, open.id),
    );
  }

  Widget _nextDayCard(
    BuildContext context,
    PlanDay day, {
    required DateTime? lastDate,
  }) {
    return _HeroCard(
      icon: Icons.calendar_today_outlined,
      title: day.name,
      subtitle: day.focus.isEmpty ? null : Text(day.focus),
      info: _dayInfo(context, day, lastDate),
      cta: FilledButton.icon(
        onPressed: () => _startDay(context, day, null),
        icon: const Icon(Icons.play_arrow),
        label: Text(context.l10n.workoutStart),
      ),
    );
  }

  /// `9 esercizi · ultima: lun 29 set` with an icon.
  Widget _dayInfo(BuildContext context, PlanDay day, DateTime? lastDate) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.fitness_center, size: 18, color: colors.onSurfaceVariant),
        const SizedBox(width: 4),
        Expanded(child: _exerciseCount(context, day, lastDate)),
      ],
    );
  }

  Widget _exerciseCount(BuildContext context, PlanDay day, DateTime? lastDate) {
    return StreamBuilder<List<PlanExerciseWithName>>(
      stream: AppScope.of(context).plans.watchDayExercises(day.id),
      builder: (context, exercises) => Text(
        _daySubtitle(context, exercises.data?.length ?? 0, lastDate),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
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
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: isNext ? _nextDayTitle(context, title) : Text(title),
        subtitle: _exerciseCount(context, day, lastDate),
        trailing: FilledButton.tonal(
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

/// The big card of the home: an icon, a title with an optional subtitle,
/// an info line and a full-width primary button.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.icon,
    required this.title,
    required this.info,
    required this.cta,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget? subtitle;
  final Widget info;
  final Widget cta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              const SizedBox(height: 12),
              info,
              const SizedBox(height: 16),
              SizedBox(height: 48, child: cta),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: colors.primaryContainer,
          child: Icon(icon, color: colors.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle case final subtitle?)
                DefaultTextStyle(
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  child: subtitle,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// `Ultimi allenamenti` with the latest finished workouts and `Vedi tutto`.
/// Nothing before the first finished workout.
class _RecentWorkouts extends StatelessWidget {
  const _RecentWorkouts({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SessionSummary>>(
      stream: AppScope.of(context).sessions.watchFinishedSessions(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const [];
        if (items.isEmpty) return const SizedBox.shrink();
        return _section(context, items.take(_recentWorkoutCount));
      },
    );
  }

  Widget _section(BuildContext context, Iterable<SessionSummary> items) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeRecentWorkouts,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(onPressed: onSeeAll, child: Text(l10n.homeSeeAll)),
          ],
        ),
        for (final item in items) _tile(context, item.session),
      ],
    );
  }

  Widget _tile(BuildContext context, WorkoutSession session) {
    final colors = Theme.of(context).colorScheme;
    final end = session.finishedAt ?? session.startedAt;
    final minutes = end.difference(session.startedAt).inMinutes;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.calendar_today_outlined),
      title: Text(
        _capitalized(DateFormat('EEE d MMM').format(session.startedAt)),
      ),
      subtitle: Text(
        context.l10n.homeRecentWorkoutSubtitle(session.dayLabel, minutes),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.check_circle,
        color: colors.primary,
        semanticLabel: context.l10n.homeWorkoutDone,
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SessionDetailScreen(sessionId: session.id),
        ),
      ),
    );
  }

  /// `dom 8 nov` → `Dom 8 nov`: the Italian locale formats weekdays in
  /// lower case.
  static String _capitalized(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
}
