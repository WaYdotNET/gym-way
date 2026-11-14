import 'dart:async';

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
import '../plans/rest_picker.dart';
import '../settings/settings_screen.dart';
import 'exercise_focus_view.dart';
import 'rest_alarm.dart';
import 'rest_countdown.dart';
import 'rest_timer.dart';
import 'session_effects.dart';
import 'session_exercise_grid.dart';
import 'session_exercise_list.dart';
import 'session_exercise_parts.dart';
import 'set_panel.dart';
import 'workout_place.dart';

enum _MenuAction { addExercise, textSize, finish }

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
  late final RestTimer _restTimer;
  late final WorkoutPlace _place;
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;

  /// Grows at every swap, so the focus view starts again at the new row.
  int _swapCount = 0;

  /// The row that a swap focused, until the session stream lists it.
  int? _awaitedFocusId;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _effects = scope.effects;
    _settings = scope.settings;
    _restTimer = scope.restTimer;
    _place = scope.workoutPlace
      ..openSession(widget.sessionId)
      ..addListener(_onPlaceMoved);
    _session = scope.sessions.watchSession(widget.sessionId);
    _exercises = scope.sessions.watchSessionExercises(widget.sessionId);
    _showRestingExercise();
    _effects.keepScreenOn(true);
  }

  /// A reopened workout shows the exercise of the running rest.
  void _showRestingExercise() {
    final rest = _restTimer.rest;
    if (rest == null || rest.sessionId != widget.sessionId) return;
    _place.show(rest.sessionExerciseId);
  }

  /// A swap moved the place to another row, or changed the exercise of the
  /// shown row.
  void _onPlaceMoved() {
    if (!mounted) return;
    setState(() {
      _swapCount++;
      _awaitedFocusId = _place.focusedId;
    });
  }

  @override
  void dispose() {
    _place.removeListener(_onPlaceMoved);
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
          if (!didPop) setState(() => _place.focusedId = null);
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
      layout == WorkoutLayout.cards && _place.focusedId != null;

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
        actions: [
          RestCountdown(
            builder: (context, rest, left) =>
                _showsRestInAppBar(layout, exercises, rest)
                ? _appBarCountdown(context, rest!, left)
                : const SizedBox.shrink(),
          ),
          _layoutToggle(context, layout),
          _menu(context),
        ],
      ),
      body: SafeArea(top: false, child: _body(exercises, layout)),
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
          _place.focusedId = null;
          _place.expansionChosen = false;
        });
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
    final finish = _allComplete(exercises) ? _finishButton(context) : null;
    if (layout == WorkoutLayout.list) {
      return SessionExerciseList(
        exercises: exercises,
        expandedId: _expandedListId(exercises),
        onExpandedChanged: _chooseListExpanded,
        buildPanel: _panel,
        footer: finish,
      );
    }
    final focusIndex = _focusIndex(exercises);
    if (focusIndex == null) {
      if (_awaitsFocusedRow) {
        return const Center(child: CircularProgressIndicator());
      }
      return SessionExerciseGrid(
        exercises: exercises,
        onOpen: (index) => _focus(exercises[index]),
        footer: finish,
      );
    }
    return ExerciseFocusView(
      // A swap can keep the row id and change the exercise, so the key
      // holds every row and exercise: the pages then load their data again.
      key: ValueKey((_swapCount, _rowsSignature(exercises))),
      exercises: exercises,
      initialIndex: focusIndex,
      onPageChanged: (index) => _focus(exercises[index]),
      buildPanel: _panel,
      footer: finish,
    );
  }

  static bool _allComplete(List<SessionExerciseWithSets> exercises) =>
      exercises.isNotEmpty && firstOpenExercise(exercises) < 0;

  /// The same action as `Termina allenamento` in the menu, on screen once
  /// every exercise is complete.
  Widget _finishButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _finish,
        child: Text(context.l10n.workoutFinish),
      ),
    );
  }

  /// A swap focused a row that the session stream does not list yet.
  bool get _awaitsFocusedRow =>
      _awaitedFocusId != null && _awaitedFocusId == _place.focusedId;

  static int _rowsSignature(List<SessionExerciseWithSets> exercises) =>
      Object.hashAll(exercises.map((e) => (e.target.id, e.target.exerciseId)));

  /// The index of the focused exercise, or `null` to show the grid.
  int? _focusIndex(List<SessionExerciseWithSets> exercises) {
    final id = _place.focusedId;
    if (id == null) return null;
    final index = exercises.indexWhere((e) => e.target.id == id);
    return index < 0 ? null : index;
  }

  void _focus(SessionExerciseWithSets exercise) =>
      setState(() => _place.focusedId = exercise.target.id);

  int? _expandedListId(List<SessionExerciseWithSets> exercises) {
    if (_place.expansionChosen) return _place.expandedId;
    final index = firstOpenExercise(exercises);
    return index < 0 ? null : exercises[index].target.id;
  }

  void _chooseListExpanded(int? id) {
    setState(() {
      _place.expansionChosen = true;
      _place.expandedId = id;
    });
  }

  /// The set panel hides its rest slot while this exercise rests, and shows
  /// the rest timer bar instead.
  Widget _panel(BuildContext context, SessionExerciseWithSets exercise) {
    return SetPanel(
      // A swap keeps the row id, so the key also holds the exercise: the
      // suggestion then loads for the new exercise.
      key: ValueKey((exercise.target.id, exercise.target.exerciseId)),
      exercise: exercise,
      rest: _restTime(context, exercise),
      onLogged: _onSetLogged,
    );
  }

  /// In the list layout the row of the logged set stays expanded, also
  /// after the exercise is complete.
  void _onSetLogged(SessionExerciseWithSets exercise) {
    if (!mounted) return;
    if (_settings.workoutLayout.value == WorkoutLayout.list) {
      _chooseListExpanded(exercise.target.id);
    }
    _startRest(exercise);
  }

  /// The session exercise whose set panel is on screen, or `null`.
  int? _shownPanelId(
    WorkoutLayout layout,
    List<SessionExerciseWithSets> exercises,
  ) {
    if (layout == WorkoutLayout.list) return _expandedListId(exercises);
    final focusIndex = _focusIndex(exercises);
    return focusIndex == null ? null : exercises[focusIndex].target.id;
  }

  bool _showsRestInAppBar(
    WorkoutLayout layout,
    List<SessionExerciseWithSets>? exercises,
    RestState? rest,
  ) {
    if (rest == null || exercises == null) return false;
    return _shownPanelId(layout, exercises) != rest.sessionExerciseId;
  }

  /// The rest time of the exercise, which a tap changes for this session.
  Widget _restTime(BuildContext context, SessionExerciseWithSets item) {
    final seconds = item.target.restSeconds;
    return Tooltip(
      message: context.l10n.workoutChangeRest,
      child: TextButton(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => _changeRest(item.target),
        child: Text(context.l10n.workoutRestTime(formatRest(seconds))),
      ),
    );
  }

  Future<void> _changeRest(SessionExercise target) async {
    final sessions = AppScope.of(context).sessions;
    final choice = await showRestSheet(context, current: target.restSeconds);
    if (choice == null) return;
    await sessions.updateRestSeconds(target.id, choice.seconds);
  }

  /// The countdown while no set panel of the resting exercise is on screen.
  /// A tap skips the rest. A paused rest shows a pause icon.
  Widget _appBarCountdown(BuildContext context, RestState rest, Duration left) {
    return ActionChip(
      avatar: Icon(rest.isPaused ? Icons.pause : Icons.timer_outlined),
      label: Text(formatCountdown(left)),
      tooltip: context.l10n.workoutSkipRest,
      onPressed: _restTimer.skip,
    );
  }

  /// A new set restarts the rest. Without a rest time, a running rest goes on.
  void _startRest(SessionExerciseWithSets exercise) {
    final seconds = exercise.target.restSeconds;
    if (seconds == null) return;
    _restTimer.start(
      sessionId: widget.sessionId,
      sessionExerciseId: exercise.target.id,
      exerciseName: exercise.exercise.name,
      seconds: seconds,
      alarm: restAlarmText(context.l10n, exercise.exercise.name),
      sound: _settings.alarmSound.value,
      vibration: _settings.alarmVibration.value,
    );
    unawaited(_warnIfAlarmBlocked());
  }

  /// The first rest asks for the notification permission. Without it the
  /// end of the rest has no alert, so the user sees a warning.
  Future<void> _warnIfAlarmBlocked() async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.restAlarmNotificationsOff;
    if (!await _restTimer.alarmBlockedFirstTime()) return;
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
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
    final saved = await AppScope.of(context).sessions
        .finishSession(widget.sessionId);
    _restTimer.clearSession(widget.sessionId);
    if (!mounted) return;
    if (!saved) return _leaveEmptySession();
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SessionDetailScreen(sessionId: widget.sessionId),
      ),
    );
  }

  /// The repository deleted the session because it had no sets, so there
  /// is no detail to show.
  void _leaveEmptySession() {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.workoutFinishedEmpty;
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
