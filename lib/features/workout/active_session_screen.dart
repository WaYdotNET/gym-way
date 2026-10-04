import 'package:adaptive_dialog/adaptive_dialog.dart';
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
import 'set_dock.dart';

enum _MenuAction { addExercise, textSize, finish }

/// A running rest countdown. [run] keys the countdown widget, so each start
/// mounts a new countdown.
typedef _Rest = ({int seconds, int run});

/// Runs one workout: logs sets, shows the rest countdown, keeps the screen on.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  late final SessionEffects _effects;
  late final AppSettings _settings;
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;

  /// `null` while no rest runs.
  _Rest? _rest;
  int _restRuns = 0;

  /// The exercise shown in the focus view of the cards layout; `null` shows
  /// the grid.
  int? _focusIndex;

  /// The last expanded row of the list layout; `null` follows the next
  /// exercise to do.
  int? _listExerciseId;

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
    final current = _currentExercise(exercises, layout);
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<WorkoutSession?>(
          stream: _session,
          builder: (context, session) => _title(context, session.data),
        ),
        actions: [_layoutToggle(context, layout), _menu(context)],
      ),
      body: _body(exercises, layout, current),
      bottomNavigationBar: _bottomArea(context, current),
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
        setState(() {
          _focusIndex = null;
          _listExerciseId = null;
        });
        _settings.setWorkoutLayout(
          toCards ? WorkoutLayout.cards : WorkoutLayout.list,
        );
      },
    );
  }

  Widget _body(
    List<SessionExerciseWithSets>? exercises,
    WorkoutLayout layout,
    SessionExerciseWithSets? current,
  ) {
    if (exercises == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (layout == WorkoutLayout.list) {
      return SessionExerciseList(
        exercises: exercises,
        currentId: current?.target.id,
        onExpansionChanged: _onListExpansionChanged,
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
      onPageChanged: (index) => setState(() => _focusIndex = index),
    );
  }

  void _onListExpansionChanged(int id, bool expanded) {
    if (expanded) {
      setState(() => _listExerciseId = id);
    } else if (_listExerciseId == id) {
      setState(() => _listExerciseId = null);
    }
  }

  /// The page of the focus view, else the last expanded row of the list,
  /// else the next exercise to do, else the last one.
  SessionExerciseWithSets? _currentExercise(
    List<SessionExerciseWithSets>? exercises,
    WorkoutLayout layout,
  ) {
    if (exercises == null || exercises.isEmpty) return null;
    final index = _currentIndex(exercises, layout);
    if (index < 0 || index >= exercises.length) return exercises.last;
    return exercises[index];
  }

  int _currentIndex(
    List<SessionExerciseWithSets> exercises,
    WorkoutLayout layout,
  ) {
    if (_isFocused(layout)) return _focusIndex!;
    final listId = layout == WorkoutLayout.list ? _listExerciseId : null;
    final listIndex = exercises.indexWhere((e) => e.target.id == listId);
    return listIndex >= 0 ? listIndex : firstOpenExercise(exercises);
  }

  /// The Scaffold keeps the bottom bar under the soft keyboard, so the
  /// keyboard inset lifts the panel above it.
  Widget _bottomArea(BuildContext context, SessionExerciseWithSets? current) {
    if (current == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SetDock(
        exercise: current,
        rest: _restIndicator(context, current),
        onLogged: _onSetLogged,
      ),
    );
  }

  /// In the list layout the panel stays on the exercise of the logged set,
  /// also after it is complete.
  void _onSetLogged(SessionExerciseWithSets exercise) {
    if (_settings.workoutLayout.value == WorkoutLayout.list) {
      _listExerciseId ??= exercise.target.id;
    }
    _startRest(exercise);
  }

  /// The rest time of the current exercise, or the running countdown.
  Widget _restIndicator(BuildContext context, SessionExerciseWithSets current) {
    final rest = _rest;
    if (rest != null) return _countdown(context, rest);
    final seconds = current.target.restSeconds;
    if (seconds == null) return const SizedBox.shrink();
    return Text(
      context.l10n.workoutRestTime(formatRest(seconds)),
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }

  /// A tap skips the rest.
  Widget _countdown(BuildContext context, _Rest rest) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.bold,
    );
    return Tooltip(
      message: context.l10n.workoutSkipRest,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _rest = null),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(rest.run),
            tween: Tween(begin: 1, end: 0),
            duration: Duration(seconds: rest.seconds),
            onEnd: _onRestComplete,
            builder: (context, left, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(value: left, strokeWidth: 3),
                ),
                const SizedBox(width: 8),
                Text(_formatCountdown(left * rest.seconds), style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Also called after a logged set. Unmounting the countdown (skip, or a
  /// new start) stops it without `onEnd`, so only a finished rest alerts.
  void _startRest(SessionExerciseWithSets exercise) {
    final seconds = exercise.target.restSeconds;
    if (!mounted || seconds == null) return;
    setState(() => _rest = (seconds: seconds, run: ++_restRuns));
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

/// `01:30`, rounded up so the countdown shows `00:00` only at the end.
String _formatCountdown(double seconds) {
  final whole = seconds.ceil();
  final minutes = (whole ~/ 60).toString().padLeft(2, '0');
  final rest = (whole % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}
