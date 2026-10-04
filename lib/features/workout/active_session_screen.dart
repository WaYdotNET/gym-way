import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../data/database.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../history/session_detail_screen.dart';
import 'exercise_focus_view.dart';
import 'session_effects.dart';
import 'session_exercise_grid.dart';
import 'session_exercise_list.dart';

enum _MenuAction { addExercise, finish }

/// Runs one workout: logs sets, shows the rest countdown, keeps the screen on.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  final _timer = CountDownController();
  late final SessionEffects _effects;
  late final AppSettings _settings;
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;
  bool _restShown = false;
  bool _skippingRest = false;

  /// The exercise that opened the focus view of the cards layout; `null`
  /// shows the grid.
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
        child: _scaffold(context, layout),
      ),
    );
  }

  bool _isFocused(WorkoutLayout layout) =>
      layout == WorkoutLayout.cards && _focusIndex != null;

  Widget _scaffold(BuildContext context, WorkoutLayout layout) {
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<WorkoutSession?>(
          stream: _session,
          builder: (context, session) => _title(context, session.data),
        ),
        actions: [_layoutToggle(context, layout), _menu(context)],
      ),
      body: StreamBuilder<List<SessionExerciseWithSets>>(
        stream: _exercises,
        builder: (context, exercises) => _body(exercises.data, layout),
      ),
      bottomNavigationBar: _restShown
          ? _restBar(context)
          : const SizedBox.shrink(),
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
        _MenuAction.finish => _finish(),
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _MenuAction.addExercise,
          child: Text(l10n.workoutAddExercise),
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
      return SessionExerciseList(
        exercises: exercises,
        onSetLogged: _onSetLogged,
      );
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
      onSetLogged: _onSetLogged,
    );
  }

  Widget _restBar(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            CircularCountDownTimer(
              controller: _timer,
              width: 64,
              height: 64,
              duration: 0,
              autoStart: false,
              isReverse: true,
              textFormat: CountdownTextFormat.MM_SS,
              fillColor: colors.primary,
              ringColor: colors.surfaceContainerHighest,
              textStyle: TextStyle(color: colors.onSurface),
              onComplete: _onRestComplete,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                l10n.workoutRest,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(onPressed: _skipRest, child: Text(l10n.workoutSkip)),
          ],
        ),
      ),
    );
  }

  /// The countdown widget is mounted only once the bar is shown, so the
  /// restart waits for the next frame.
  void _onSetLogged(int? restSeconds) {
    if (!mounted) return;
    setState(() => _restShown = true);
    if (restSeconds == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _timer.restart(duration: restSeconds),
    );
  }

  /// `reset()` moves the countdown to its end, which fires `onComplete`;
  /// a skipped rest must not alert.
  void _skipRest() {
    _skippingRest = true;
    _timer.reset();
    _skippingRest = false;
  }

  void _onRestComplete() {
    if (_skippingRest) return;
    _effects.alertRestFinished();
  }

  Future<void> _addExercise() async {
    final exercise = await pickExercise(context);
    if (exercise == null || !mounted) return;
    await AppScope.of(
      context,
    ).sessions.addExerciseToSession(widget.sessionId, exercise.id);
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
