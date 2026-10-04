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
import 'session_exercise_parts.dart';

/// Called after a set of this exercise is saved.
typedef SetLoggedCallback = void Function(SessionExerciseWithSets exercise);

/// The footer of an exercise card: the exercise, its set count, its rest,
/// and the entry row for the next set. The card puts it on its own surface.
class SetPanel extends StatelessWidget {
  const SetPanel({
    super.key,
    required this.exercise,
    required this.rest,
    required this.onLogged,
  });

  final SessionExerciseWithSets exercise;

  /// The rest time, or the running countdown, at the end of the info line.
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
          // As tall as the countdown, so the panel keeps its height when a
          // rest starts.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(child: _SetProgress(exercise)),
                const SizedBox(width: 8),
                rest,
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
        ],
      ),
    );
  }
}

/// `Serie 2/4`: the next work set of the target. A complete exercise shows
/// the done count and a check, and still accepts extra sets. The card above
/// already shows the exercise name.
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

/// Weight and reps (or minutes) prefilled from the last session, then
/// `Fatto`, in one row.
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

  /// Height at the bottom of the content that a floating snack bar takes.
  static const _snackBarZone = 96.0;

  SessionExercise get _target => widget.exercise.target;

  bool get _isDuration => _target.targetDurationSeconds != null;

  @override
  void initState() {
    super.initState();
    if (_isDuration) return;
    unawaited(
      AppScope.of(context).sessions
          .suggestionFor(
            target: _target,
            workSetIndex: workSetCount(widget.exercise),
            currentSessionId: _target.sessionId,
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
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormBuilder(
      key: _formKey,
      initialValue: _initialValues(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isDuration)
            _field('minutes', l10n.setMinutesLabel, _integerBetween(1, 300))
          else ...[
            _field(
              'weight',
              l10n.setWeightLabel,
              (text) => isValidWeight(text) ? null : l10n.setInvalidWeight,
              decimal: true,
            ),
            const SizedBox(width: 8),
            _field('reps', l10n.setRepsLabel, _integerBetween(1, 200)),
          ],
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            onPressed: _submit,
            icon: const Icon(Icons.check),
            label: Text(l10n.workoutDone),
          ),
        ],
      ),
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
    _saving = true;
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
      _saving = false;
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

String _fieldText(num? value) => value == null ? '' : formatNumber(value);

FormFieldValidator<String> _integerBetween(int min, int max) {
  return FormBuilderValidators.compose([
    FormBuilderValidators.required(),
    FormBuilderValidators.integer(),
    FormBuilderValidators.between(min, max),
  ]);
}
