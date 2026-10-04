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
import 'session_effects.dart';
import 'session_exercise_grid.dart';
import 'session_exercise_list.dart';
import 'session_exercise_parts.dart';
import 'set_panel.dart';

enum _MenuAction { addExercise, textSize, finish }

/// Runs one workout: logs sets, shows the rest countdown, keeps the screen on.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen>
    with SingleTickerProviderStateMixin {
  late final SessionEffects _effects;
  late final AppSettings _settings;
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;

  /// Runs from 0 to 1 over the rest time. It is the one rest clock of the
  /// screen, so the countdown keeps running while no card shows it.
  late final AnimationController _rest = AnimationController(vsync: this)
    ..addStatusListener(_onRestStatus);

  /// The session exercise whose logged set started the rest; `null` while no
  /// rest runs.
  int? _restExerciseId;

  /// The exercise shown in the focus view of the cards layout; `null` shows
  /// the grid.
  int? _focusIndex;

  /// The expanded row of the list layout, once the user expands or collapses
  /// a row or logs a set. Before that, the next exercise to do is expanded.
  int? _listExpandedId;
  bool _listExpansionChosen = false;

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
    _rest.dispose();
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
        actions: [
          if (_showsRestInAppBar(layout, exercises)) _appBarCountdown(context),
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
          _focusIndex = null;
          _listExpansionChosen = false;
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
    if (layout == WorkoutLayout.list) {
      return SessionExerciseList(
        exercises: exercises,
        expandedId: _expandedListId(exercises),
        onExpandedChanged: _chooseListExpanded,
        buildPanel: _panel,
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
      buildPanel: _panel,
    );
  }

  int? _expandedListId(List<SessionExerciseWithSets> exercises) {
    if (_listExpansionChosen) return _listExpandedId;
    final index = firstOpenExercise(exercises);
    return index < 0 ? null : exercises[index].target.id;
  }

  void _chooseListExpanded(int? id) {
    setState(() {
      _listExpansionChosen = true;
      _listExpandedId = id;
    });
  }

  Widget _panel(BuildContext context, SessionExerciseWithSets exercise) {
    return SetPanel(
      exercise: exercise,
      rest: _restIndicator(context, exercise),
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
    final focusIndex = _focusIndex;
    if (focusIndex == null || focusIndex >= exercises.length) return null;
    return exercises[focusIndex].target.id;
  }

  bool _showsRestInAppBar(
    WorkoutLayout layout,
    List<SessionExerciseWithSets>? exercises,
  ) {
    final restId = _restExerciseId;
    if (restId == null || exercises == null) return false;
    return _shownPanelId(layout, exercises) != restId;
  }

  /// The countdown of the rest this exercise started, else its rest time,
  /// which a tap changes for this session.
  Widget _restIndicator(BuildContext context, SessionExerciseWithSets item) {
    if (_restExerciseId == item.target.id) return _panelCountdown(context);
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

  /// A tap skips the rest.
  Widget _panelCountdown(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.bold,
    );
    return Tooltip(
      message: context.l10n.workoutSkipRest,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _skipRest,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: AnimatedBuilder(
            animation: _rest,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    value: 1 - _rest.value,
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(width: 8),
                Text(_restLeft(), style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The countdown while no set panel of the resting exercise is on screen.
  /// A tap skips the rest.
  Widget _appBarCountdown(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.timer_outlined),
      label: AnimatedBuilder(
        animation: _rest,
        builder: (context, _) => Text(_restLeft()),
      ),
      tooltip: context.l10n.workoutSkipRest,
      onPressed: _skipRest,
    );
  }

  String _restLeft() {
    final seconds = _rest.duration?.inSeconds ?? 0;
    return _formatCountdown((1 - _rest.value) * seconds);
  }

  /// A new set restarts the rest. Without a rest time, a running rest goes on.
  void _startRest(SessionExerciseWithSets exercise) {
    final seconds = exercise.target.restSeconds;
    if (seconds == null) return;
    setState(() => _restExerciseId = exercise.target.id);
    _rest
      ..duration = Duration(seconds: seconds)
      ..forward(from: 0);
  }

  /// `stop` does not complete the animation, so a skipped rest does not alert.
  void _skipRest() {
    _rest.stop();
    setState(() => _restExerciseId = null);
  }

  void _onRestStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _restExerciseId == null) return;
    setState(() => _restExerciseId = null);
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
