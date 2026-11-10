import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../data/session_repository.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/rest_timer_bar.dart';
import 'rest_countdown.dart';
import 'rest_timer.dart';
import 'session_exercise_parts.dart';

/// Called after a set of this exercise is saved.
typedef SetLoggedCallback = void Function(SessionExerciseWithSets exercise);

/// The bottom of an exercise: its set count, its rest time, the entry row
/// of the next set with `Fatto`, and the rest timer bar while a rest of
/// this exercise runs. The card or the list row puts it on its own surface.
class SetPanel extends StatelessWidget {
  const SetPanel({
    super.key,
    required this.exercise,
    required this.rest,
    required this.onLogged,
  });

  final SessionExerciseWithSets exercise;

  /// The rest time at the end of the info line. It is hidden while a rest
  /// of this exercise runs, because the [RestTimerBar] shows the countdown.
  final Widget rest;
  final SetLoggedCallback onLogged;

  @override
  Widget build(BuildContext context) {
    // Android keeps a field focused after the keyboard closes, so a tap on
    // the content above releases it. The scope limits the unfocus to the
    // panel fields.
    return FocusScope(
      child: Builder(
        builder: (scopeContext) => TapRegion(
          onTapOutside: (_) => FocusScope.of(scopeContext).unfocus(),
          child: _panel(scopeContext),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(child: _SetProgress(exercise)),
                const SizedBox(width: 8),
                _restSlot(),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // A new state, and a new suggestion, after each logged set.
          _SetEntryRow(
            key: ValueKey((exercise.target.id, exercise.sets.length)),
            panel: context,
            exercise: exercise,
            onLogged: onLogged,
          ),
          _timerBar(),
        ],
      ),
    );
  }

  bool _isResting(RestState? rest) =>
      rest?.sessionExerciseId == exercise.target.id;

  Widget _restSlot() {
    return RestCountdown(
      builder: (context, state, left) =>
          _isResting(state) ? const SizedBox.shrink() : rest,
    );
  }

  /// Separate countdowns for the slot and the bar keep the entry row out
  /// of the rebuild of each second.
  Widget _timerBar() {
    return RestCountdown(
      builder: (context, state, left) {
        if (!_isResting(state)) return const SizedBox.shrink();
        final timer = AppScope.of(context).restTimer;
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: RestTimerBar(
            left: left,
            total: Duration(seconds: state!.totalSeconds),
            paused: state.isPaused,
            onPause: timer.pause,
            onResume: timer.resume,
            onSkip: timer.skip,
          ),
        );
      },
    );
  }
}

/// `Serie 2/4`: the next work set of the target. A complete exercise shows
/// the done count and a check, and still accepts extra sets. The header
/// above already shows the exercise name.
class _SetProgress extends StatelessWidget {
  const _SetProgress(this.item);

  final SessionExerciseWithSets item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final complete = isExerciseComplete(item);
    return Row(
      children: [
        Flexible(
          child: Text(
            _setLabel(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (complete) ...[
          const SizedBox(width: 4),
          Icon(Icons.check_circle, size: 18, color: theme.colorScheme.primary),
        ],
      ],
    );
  }

  String _setLabel(BuildContext context) {
    final l10n = context.l10n;
    final done = workSetCount(item);
    final targetSets = item.target.targetSets;
    if (targetSets == null) return l10n.workoutSetNumber(done + 1);
    final number = isExerciseComplete(item) ? done : done + 1;
    return l10n.workoutSetOfTarget(number, targetSets);
  }
}

/// Weight and reps (or minutes) prefilled from the last session, with a
/// quick button that adds the weight step or one rep, then a full-width
/// `Fatto` below them.
class _SetEntryRow extends StatefulWidget {
  const _SetEntryRow({
    super.key,
    required this.panel,
    required this.exercise,
    required this.onLogged,
  });

  /// The context of the whole set panel, to keep the snack bar off it.
  final BuildContext panel;
  final SessionExerciseWithSets exercise;
  final SetLoggedCallback onLogged;

  @override
  State<_SetEntryRow> createState() => _SetEntryRowState();
}

class _SetEntryRowState extends State<_SetEntryRow> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _saving = false;

  /// The suggested weight when the progression rule fired, else null.
  double? _progressionKg;

  /// Height at the bottom of the content that a floating snack bar takes.
  static const _snackBarZone = 96.0;

  SessionExercise get _target => widget.exercise.target;

  bool get _isDuration => _target.targetDurationSeconds != null;

  @override
  void initState() {
    super.initState();
    if (_isDuration) return;
    final scope = AppScope.of(context);
    unawaited(
      scope.sessions
          .suggestionFor(
            target: _target,
            workSetIndex: workSetCount(widget.exercise),
            currentSessionId: _target.sessionId,
            weightStep: scope.settings.weightStep.value,
          )
          .then(_applySuggestion),
    );
  }

  /// The form starts from the plan target, which is also the suggestion
  /// without history, so the common case does not flash.
  void _applySuggestion(SetSuggestion suggestion) {
    if (!mounted) return;
    _formKey.currentState?.patchValue({
      'weight': _fieldText(suggestion.weightKg),
      'reps': _fieldText(suggestion.reps),
    });
    if (suggestion.isProgression) {
      setState(() => _progressionKg = suggestion.weightKg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressionKg = _progressionKg;
    return FormBuilder(
      key: _formKey,
      initialValue: _initialValues(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (progressionKg != null) _ProgressionHint(progressionKg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _fields(context),
          ),
          const SizedBox(height: 12),
          _doneButton(context),
        ],
      ),
    );
  }

  /// `+2,5` with the weight step of the settings.
  Widget _weightStepButton(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<double>(
      valueListenable: AppScope.of(context).settings.weightStep,
      builder: (context, step, _) {
        final label = formatNumber(step);
        return _QuickButton(
          label: '+$label',
          tooltip: l10n.setWeightIncrease(label),
          onPressed: () => _addToField('weight', step),
        );
      },
    );
  }

  /// Adds [amount] to the number in the field [name]. An empty or invalid
  /// field counts as zero.
  void _addToField(String name, double amount) {
    final field = _formKey.currentState?.fields[name];
    if (field == null) return;
    final current = parseWeight(field.value as String?) ?? 0;
    field.didChange(_fieldText(current + amount));
  }

  /// Each field has its quick button on the right, so the buttons add no
  /// height to the panel.
  List<Widget> _fields(BuildContext context) {
    final l10n = context.l10n;
    if (_isDuration) {
      return [_field('minutes', l10n.setMinutesLabel, _integerBetween(1, 300))];
    }
    return [
      _field(
        'weight',
        l10n.setWeightLabel,
        (text) => isValidWeight(text) ? null : l10n.setInvalidWeight,
        decimal: true,
      ),
      const SizedBox(width: 8),
      _weightStepButton(context),
      const SizedBox(width: 12),
      _field('reps', l10n.setRepsLabel, _integerBetween(1, 200)),
      const SizedBox(width: 8),
      _QuickButton(
        label: '+1',
        tooltip: l10n.setRepsIncrease,
        onPressed: () => _addToField('reps', 1),
      ),
    ];
  }

  /// Disabled while the set is saved, so a second tap cannot log it twice.
  Widget _doneButton(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: _saving ? null : _submit,
      icon: _saving
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.check),
      label: Text(context.l10n.workoutDone),
    );
  }

  Widget _field(
    String name,
    String label,
    FormFieldValidator<String> validator, {
    bool decimal = false,
  }) {
    return Expanded(
      child: FormBuilderTextField(
        name: name,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        textInputAction: TextInputAction.done,
        validator: validator,
      ),
    );
  }

  Map<String, dynamic> _initialValues() {
    if (_isDuration) {
      return {'minutes': '${_target.targetDurationSeconds! ~/ 60}'};
    }
    return {
      'weight': _fieldText(_target.targetWeightKg),
      'reps': _fieldText(_target.targetReps),
    };
  }

  /// `_saving` blocks a double tap while the set is saved, and is always
  /// reset, so a failed save leaves `Fatto` working.
  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (_saving || form == null || !form.saveAndValidate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    final margin = _snackBarMargin();
    final int setId;
    try {
      setId = await _logSet(scope.sessions, form.value);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.workoutSetSaveFailed)));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    unawaited(HapticFeedback.mediumImpact());
    widget.onLogged(widget.exercise);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.workoutSetLogged),
          behavior: SnackBarBehavior.floating,
          margin: margin,
          // A snack bar with an action persists by default.
          persist: false,
          action: SnackBarAction(
            label: l10n.workoutUndo,
            onPressed: () => _undo(scope, setId),
          ),
        ),
      );
  }

  /// The rest that the undone set started goes away with it.
  void _undo(AppScope scope, int setId) {
    final timer = scope.restTimer;
    if (timer.rest?.sessionExerciseId == _target.id) timer.skip();
    unawaited(scope.sessions.deleteSet(setId));
  }

  /// A panel at the bottom of the screen lifts the snack bar above it, so
  /// the snack bar covers neither `Fatto` nor the rest countdown. `null`
  /// keeps the default place.
  EdgeInsets? _snackBarMargin() {
    final panel = widget.panel.findRenderObject();
    final body = Scaffold.maybeOf(context)?.context.findRenderObject();
    if (panel is! RenderBox || body is! RenderBox) return null;
    final panelTop = panel.localToGlobal(Offset.zero).dy;
    final panelBottom = panelTop + panel.size.height;
    final contentBottom =
        body.localToGlobal(Offset(0, body.size.height)).dy -
        MediaQuery.viewInsetsOf(context).bottom;
    if (contentBottom - panelBottom > _snackBarZone) return null;
    return EdgeInsets.fromLTRB(16, 0, 16, contentBottom - panelTop + 8);
  }

  Future<int> _logSet(SessionRepository sessions, Map<String, dynamic> values) {
    if (_isDuration) {
      return sessions.logSet(
        sessionExerciseId: _target.id,
        durationSeconds: int.parse((values['minutes'] as String).trim()) * 60,
      );
    }
    return sessions.logSet(
      sessionExerciseId: _target.id,
      reps: int.parse((values['reps'] as String).trim()),
      weightKg: parseWeight(values['weight'] as String?),
    );
  }
}

/// `Hai completato tutte le ripetizioni: prova 32,5 kg` above the fields.
class _ProgressionHint extends StatelessWidget {
  const _ProgressionHint(this.weightKg);

  final double weightKg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.trending_up, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.setProgressionHint(formatNumber(weightKg)),
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small tonal button with a 48 dp touch target, centred on the 56 dp
/// outlined field next to it.
class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Tooltip(
        message: tooltip,
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: onPressed,
          child: Text(label, maxLines: 1),
        ),
      ),
    );
  }
}

String _fieldText(num? value) => value == null ? '' : formatNumber(value);

FormFieldValidator<String> _integerBetween(int min, int max) {
  return FormBuilderValidators.compose([
    FormBuilderValidators.required(),
    FormBuilderValidators.integer(),
    FormBuilderValidators.between(min, max),
  ]);
}
