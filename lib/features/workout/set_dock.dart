import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../data/session_repository.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import 'session_exercise_parts.dart';

/// Called after a set of this exercise is saved.
typedef SetLoggedCallback = void Function(SessionExerciseWithSets exercise);

/// The pinned bottom panel of the active workout: the current exercise, its
/// rest, and the entry row for the next set. It never scrolls away.
class SetDock extends StatelessWidget {
  const SetDock({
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
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // As tall as the countdown, so the panel keeps its height
              // when a rest starts.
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
                exercise: exercise,
                onLogged: onLogged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `Chest press · Serie 2/4`: the next work set of the target. A complete
/// exercise shows the done count and a check, and still accepts extra sets.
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
            item.exercise.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        Flexible(
          child: Text(
            ' · ${_setLabel(context)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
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
    required this.exercise,
    required this.onLogged,
  });

  final SessionExerciseWithSets exercise;
  final SetLoggedCallback onLogged;

  @override
  State<_SetEntryRow> createState() => _SetEntryRowState();
}

class _SetEntryRowState extends State<_SetEntryRow> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _saving = false;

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
      'weight': _formatNumber(suggestion.weightKg),
      'reps': _formatNumber(suggestion.reps),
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
              (text) => _isValidWeight(text) ? null : l10n.setInvalidWeight,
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
      'weight': _formatNumber(_target.targetWeightKg),
      'reps': _formatNumber(_target.targetReps),
    };
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (_saving || form == null || !form.saveAndValidate()) return;
    _saving = true;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final sessions = AppScope.of(context).sessions;
    final setId = await _logSet(sessions, form.value);
    unawaited(HapticFeedback.mediumImpact());
    widget.onLogged(widget.exercise);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.workoutSetLogged),
          behavior: SnackBarBehavior.floating,
          // A snack bar with an action persists by default.
          persist: false,
          action: SnackBarAction(
            label: l10n.workoutUndo,
            onPressed: () => sessions.deleteSet(setId),
          ),
        ),
      );
  }

  Future<int> _logSet(SessionRepository sessions, Map<String, dynamic> values) {
    if (_isDuration) {
      return sessions.logSet(
        sessionExerciseId: _target.id,
        isWarmup: false,
        durationSeconds: int.parse((values['minutes'] as String).trim()) * 60,
      );
    }
    return sessions.logSet(
      sessionExerciseId: _target.id,
      isWarmup: false,
      reps: int.parse((values['reps'] as String).trim()),
      weightKg: parseWeight(values['weight'] as String?),
    );
  }
}

String _formatNumber(num? value) =>
    value == null ? '' : NumberFormat('0.##').format(value);

FormFieldValidator<String> _integerBetween(int min, int max) {
  return FormBuilderValidators.compose([
    FormBuilderValidators.required(),
    FormBuilderValidators.integer(),
    FormBuilderValidators.between(min, max),
  ]);
}

/// Empty is valid: a set can be logged without a weight.
bool _isValidWeight(String? text) {
  if (text == null || text.trim().isEmpty) return true;
  final kg = parseWeight(text);
  return kg != null && kg >= 0 && kg <= 500;
}
