import 'dart:math' as math;

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../history/session_detail_screen.dart';
import '../settings/settings_screen.dart';
import 'exercise_focus_view.dart';
import 'session_effects.dart';
import 'session_exercise_grid.dart';
import 'session_exercise_list.dart';
import 'session_exercise_parts.dart';

enum _MenuAction { addExercise, textSize, finish }

/// A running rest countdown. [run] keys the countdown widget, so each start
/// mounts a new countdown.
typedef _Rest = ({int seconds, String exercise, int run});

/// Runs one workout: logs sets, shows the rest countdown, keeps the screen on.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  static const _restBarHeight = 120.0;
  static const _countdownSize = 96.0;
  static const _restBarPadding = 8.0;

  late final SessionEffects _effects;
  late final AppSettings _settings;
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;

  /// `null` while the rest bar is idle.
  _Rest? _rest;
  int _restRuns = 0;

  /// The exercise shown in the focus view of the cards layout; `null` shows
  /// the grid.
  int? _focusIndex;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _effects = scope.effects;
    _settings = scope.settings;
    _session = scope.sessions.watchSession(widget.sessionId);
    _exercises = scope.sessions.watchSessionExercises(widget.sessionId);
    _effects.keepScreenOn(true);
  }

  @override
  void dispose() {
    _effects.keepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<WorkoutLayout>(
      valueListenable: _settings.workoutLayout,
      builder: (context, layout, _) => PopScope(
        canPop: !_isFocused(layout),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _focusIndex = null);
        },
        child: StreamBuilder<List<SessionExerciseWithSets>>(
          stream: _exercises,
          builder: (context, exercises) =>
              _scaffold(context, layout, exercises.data),
        ),
      ),
    );
  }

  bool _isFocused(WorkoutLayout layout) =>
      layout == WorkoutLayout.cards && _focusIndex != null;

  Widget _scaffold(
    BuildContext context,
    WorkoutLayout layout,
    List<SessionExerciseWithSets>? exercises,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<WorkoutSession?>(
          stream: _session,
          builder: (context, session) => _title(context, session.data),
        ),
        actions: [_layoutToggle(context, layout), _menu(context)],
      ),
      body: _body(exercises, layout),
      bottomNavigationBar: _restBar(
        context,
        _currentExercise(exercises, layout),
      ),
    );
  }

  Widget _title(BuildContext context, WorkoutSession? session) {
    if (session == null) return const SizedBox.shrink();
    final startedAt = DateFormat('HH:mm').format(session.startedAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(session.dayLabel),
        Text(
          context.l10n.workoutStartedAt(startedAt),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _menu(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<_MenuAction>(
      icon: const Icon(Icons.more_vert),
      tooltip: l10n.workoutMenuTooltip,
      onSelected: (action) => switch (action) {
        _MenuAction.addExercise => _addExercise(),
        _MenuAction.textSize => _pickTextScale(),
        _MenuAction.finish => _finish(),
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _MenuAction.addExercise,
          child: Text(l10n.workoutAddExercise),
        ),
        PopupMenuItem(
          value: _MenuAction.textSize,
          child: Text(l10n.settingsTextSize),
        ),
        PopupMenuItem(
          value: _MenuAction.finish,
          child: Text(l10n.workoutFinish),
        ),
      ],
    );
  }

  Widget _layoutToggle(BuildContext context, WorkoutLayout layout) {
    final l10n = context.l10n;
    final toCards = layout == WorkoutLayout.list;
    return IconButton(
      icon: Icon(toCards ? Icons.grid_view : Icons.view_agenda),
      tooltip: toCards ? l10n.workoutCardsView : l10n.workoutListView,
      onPressed: () {
        setState(() => _focusIndex = null);
        _settings.setWorkoutLayout(
          toCards ? WorkoutLayout.cards : WorkoutLayout.list,
        );
      },
    );
  }

  Widget _body(List<SessionExerciseWithSets>? exercises, WorkoutLayout layout) {
    if (exercises == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (layout == WorkoutLayout.list) {
      return SessionExerciseList(exercises: exercises, onSetLogged: _startRest);
    }
    final focusIndex = _focusIndex;
    if (focusIndex == null) {
      return SessionExerciseGrid(
        exercises: exercises,
        onOpen: (index) => setState(() => _focusIndex = index),
      );
    }
    return ExerciseFocusView(
      exercises: exercises,
      initialIndex: focusIndex,
      onPageChanged: (index) => setState(() => _focusIndex = index),
      onSetLogged: _startRest,
    );
  }

  /// The page of the focus view, else the next exercise to do, else the
  /// last one.
  SessionExerciseWithSets? _currentExercise(
    List<SessionExerciseWithSets>? exercises,
    WorkoutLayout layout,
  ) {
    if (exercises == null || exercises.isEmpty) return null;
    final index = _isFocused(layout)
        ? _focusIndex!
        : firstOpenExercise(exercises);
    if (index < 0 || index >= exercises.length) return exercises.last;
    return exercises[index];
  }

  /// Always shown, and as tall as the countdown, so the body keeps the same
  /// height during the workout.
  Widget _restBar(BuildContext context, SessionExerciseWithSets? current) {
    final rest = _rest;
    final colors = Theme.of(context).colorScheme;
    final countdownSize = MediaQuery.textScalerOf(context)
        .scale(_countdownSize);
    final height = math.max(
      _restBarHeight,
      countdownSize + 2 * _restBarPadding,
    );
    return Material(
      color: rest == null ? colors.surfaceContainer : colors.primaryContainer,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: _restBarPadding,
            ),
            child: rest == null
                ? _idleRest(context, current)
                : _runningRest(context, rest, countdownSize),
          ),
        ),
      ),
    );
  }

  Widget _idleRest(BuildContext context, SessionExerciseWithSets? current) {
    final l10n = context.l10n;
    final seconds = current?.target.restSeconds;
    final label = seconds == null
        ? l10n.workoutNoRest
        : l10n.workoutRestTime(formatRest(seconds));
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: seconds == null ? null : () => _startRest(current!),
          icon: const Icon(Icons.timer),
          label: Text(l10n.workoutStartRest),
        ),
      ],
    );
  }

  Widget _runningRest(BuildContext context, _Rest rest, double size) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final onColor = theme.colorScheme.onPrimaryContainer;
    return Row(
      children: [
        CircularCountDownTimer(
          key: ValueKey(rest.run),
          width: size,
          height: size,
          duration: rest.seconds,
          isReverse: true,
          textFormat: CountdownTextFormat.MM_SS,
          strokeWidth: 8,
          fillColor: theme.colorScheme.primary,
          ringColor: theme.colorScheme.surface,
          textStyle: textTheme.headlineMedium?.copyWith(
            color: onColor,
            fontWeight: FontWeight.bold,
          ),
          onComplete: _onRestComplete,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.workoutRest,
                style: textTheme.titleLarge?.copyWith(color: onColor),
              ),
              Text(
                rest.exercise,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(color: onColor),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _rest = null),
          child: Text(context.l10n.workoutSkip),
        ),
      ],
    );
  }

  /// Also called after a logged set. Unmounting the countdown (skip, or a
  /// new start) stops it without `onComplete`, so only a finished rest
  /// alerts.
  void _startRest(SessionExerciseWithSets exercise) {
    final seconds = exercise.target.restSeconds;
    if (!mounted || seconds == null) return;
    setState(
      () => _rest = (
        seconds: seconds,
        exercise: exercise.exercise.name,
        run: ++_restRuns,
      ),
    );
  }

  void _onRestComplete() {
    if (!mounted) return;
    setState(() => _rest = null);
    _effects.alertRestFinished();
  }

  Future<void> _pickTextScale() async {
    final l10n = context.l10n;
    final scale = await showModalActionSheet<double>(
      context: context,
      title: l10n.settingsTextSize,
      actions: [
        for (final (value, label) in textScaleOptions(l10n))
          SheetAction(key: value, label: label),
      ],
    );
    if (scale == null) return;
    await _settings.setTextScale(scale);
  }

  Future<void> _addExercise() async {
    final exercise = await pickExercise(context);
    if (exercise == null || !mounted) return;
    await AppScope.of(context).sessions
        .addExerciseToSession(widget.sessionId, exercise.id);
  }

  Future<void> _finish() async {
    final result = await showOkCancelAlertDialog(
      context: context,
      title: context.l10n.workoutFinish,
    );
    if (result != OkCancelResult.ok || !mounted) return;
    await AppScope.of(context).sessions.finishSession(widget.sessionId);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SessionDetailScreen(sessionId: widget.sessionId),
      ),
    );
  }
}
