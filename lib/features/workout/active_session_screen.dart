import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_library_screen.dart';
import '../exercises/exercise_thumbnail.dart';
import '../history/session_detail_screen.dart';
import 'session_effects.dart';
import 'set_edit_sheet.dart';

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
  late final Stream<WorkoutSession?> _session;
  late final Stream<List<SessionExerciseWithSets>> _exercises;
  bool _restShown = false;
  bool _skippingRest = false;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _effects = scope.effects;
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
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<WorkoutSession?>(
          stream: _session,
          builder: (context, session) => _title(context, session.data),
        ),
        actions: [_menu(context)],
      ),
      body: StreamBuilder<List<SessionExerciseWithSets>>(
        stream: _exercises,
        builder: (context, exercises) => _exerciseList(exercises.data),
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

  Widget _exerciseList(List<SessionExerciseWithSets>? exercises) {
    if (exercises == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final firstOpen = exercises.indexWhere((e) => !_isComplete(e));
    return ListView.builder(
      itemCount: exercises.length,
      itemBuilder: (context, index) =>
          _exerciseTile(context, exercises[index], index == firstOpen),
    );
  }

  Widget _exerciseTile(
    BuildContext context,
    SessionExerciseWithSets item,
    bool expanded,
  ) {
    return ExpansionTile(
      key: ValueKey(item.target.id),
      initiallyExpanded: expanded,
      leading: GestureDetector(
        onLongPress: () => showExerciseActionsSheet(context, item.exercise),
        child: ExerciseThumbnail(item.exercise),
      ),
      title: Text(item.exercise.name),
      subtitle: Text(_targetText(context, item.target)),
      trailing: _progressBadge(context, item),
      children: [
        for (final set in item.sets) _setTile(context, set),
        _SetEntryForm(
          key: ValueKey(item.sets.length),
          exercise: item,
          onLogged: _onSetLogged,
        ),
      ],
    );
  }

  String _targetText(BuildContext context, SessionExercise target) {
    final line = context.l10n.workoutTargetLine(
      formatTarget(
        sets: target.targetSets,
        reps: target.targetReps,
        durationSeconds: target.targetDurationSeconds,
      ),
      formatRest(target.restSeconds),
      formatWeight(target.targetWeightKg),
    );
    return target.notes.isEmpty ? line : '$line\n${target.notes}';
  }

  Widget _progressBadge(BuildContext context, SessionExerciseWithSets item) {
    final done = _workSetCount(item);
    final targetSets = item.target.targetSets;
    final label = Text(targetSets == null ? '$done' : '$done/$targetSets');
    if (!_isComplete(item)) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        label,
        const SizedBox(width: 4),
        Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
      ],
    );
  }

  Widget _setTile(BuildContext context, SetLog set) {
    final l10n = context.l10n;
    final duration = set.durationSeconds;
    final text = duration == null
        ? l10n.workoutSetWeightRow(
            set.setNumber,
            formatWeight(set.weightKg),
            set.reps?.toString() ?? '—',
          )
        : l10n.workoutSetDurationRow(set.setNumber, duration ~/ 60);
    return ListTile(
      dense: true,
      leading: set.isWarmup ? Text(l10n.workoutWarmupShort) : null,
      title: Text(text),
      trailing: Text(DateFormat('HH:mm').format(set.completedAt)),
      onLongPress: () => showSetEditSheet(context, set),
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

int _workSetCount(SessionExerciseWithSets item) =>
    item.sets.where((set) => !set.isWarmup).length;

/// Without a target set count, one work set completes the exercise.
bool _isComplete(SessionExerciseWithSets item) {
  final targetSets = item.target.targetSets ?? 1;
  return _workSetCount(item) >= targetSets;
}

/// Entry form for the next set, prefilled from the last session.
///
/// The parent keys it by the number of logged sets, so a new state (and a new
/// suggestion) replaces it after each logged set.
class _SetEntryForm extends StatefulWidget {
  const _SetEntryForm({
    super.key,
    required this.exercise,
    required this.onLogged,
  });

  final SessionExerciseWithSets exercise;
  final void Function(int? restSeconds) onLogged;

  @override
  State<_SetEntryForm> createState() => _SetEntryFormState();
}

class _SetEntryFormState extends State<_SetEntryForm> {
  final _formKey = GlobalKey<FormBuilderState>();
  late final Future<SetSuggestion> _suggestion;

  SessionExercise get _target => widget.exercise.target;

  bool get _isDuration => _target.targetDurationSeconds != null;

  @override
  void initState() {
    super.initState();
    _suggestion = AppScope.of(context).sessions.suggestionFor(
      target: _target,
      workSetIndex: _workSetCount(widget.exercise),
      currentSessionId: _target.sessionId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SetSuggestion>(
      future: _suggestion,
      builder: (context, suggestion) {
        final data = suggestion.data;
        if (data == null) return const LinearProgressIndicator();
        return FormBuilder(
          key: _formKey,
          initialValue: _initialValues(data),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                ...(_isDuration ? _durationFields() : _weightFields()),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _submit,
                    child: Text(context.l10n.workoutDone),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Map<String, dynamic> _initialValues(SetSuggestion suggestion) {
    if (_isDuration) {
      return {'minutes': '${_target.targetDurationSeconds! ~/ 60}'};
    }
    final weight = suggestion.weightKg;
    return {
      'weight': weight == null ? '' : NumberFormat('0.##').format(weight),
      'reps': suggestion.reps?.toString() ?? '',
      'warmup': false,
    };
  }

  List<Widget> _weightFields() {
    final l10n = context.l10n;
    return [
      FormBuilderTextField(
        name: 'weight',
        decoration: InputDecoration(labelText: l10n.setWeightLabel),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (text) =>
            _isValidWeight(text) ? null : l10n.setInvalidWeight,
      ),
      FormBuilderTextField(
        name: 'reps',
        decoration: InputDecoration(labelText: l10n.setRepsLabel),
        keyboardType: TextInputType.number,
        validator: FormBuilderValidators.compose([
          FormBuilderValidators.required(),
          FormBuilderValidators.integer(),
          FormBuilderValidators.between(1, 200),
        ]),
      ),
      FormBuilderCheckbox(
        name: 'warmup',
        title: Text(l10n.workoutWarmupLabel),
      ),
    ];
  }

  List<Widget> _durationFields() {
    return [
      FormBuilderTextField(
        name: 'minutes',
        decoration: InputDecoration(labelText: context.l10n.setMinutesLabel),
        keyboardType: TextInputType.number,
        validator: FormBuilderValidators.compose([
          FormBuilderValidators.required(),
          FormBuilderValidators.integer(),
          FormBuilderValidators.between(1, 300),
        ]),
      ),
    ];
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.saveAndValidate()) return;
    final values = form.value;
    final sessions = AppScope.of(context).sessions;
    if (_isDuration) {
      await sessions.logSet(
        sessionExerciseId: _target.id,
        isWarmup: false,
        durationSeconds: int.parse((values['minutes'] as String).trim()) * 60,
      );
    } else {
      await sessions.logSet(
        sessionExerciseId: _target.id,
        isWarmup: values['warmup'] == true,
        reps: int.parse((values['reps'] as String).trim()),
        weightKg: parseWeight(values['weight'] as String?),
      );
    }
    widget.onLogged(_target.restSeconds);
  }
}

/// Empty is valid: a set can be logged without a weight.
bool _isValidWeight(String? text) {
  if (text == null || text.trim().isEmpty) return true;
  final kg = parseWeight(text);
  return kg != null && kg >= 0 && kg <= 500;
}
