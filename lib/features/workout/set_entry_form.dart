import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import 'session_exercise_parts.dart';

/// Called after a set is saved, with the rest of the exercise.
typedef SetLoggedCallback = void Function(int? restSeconds);

/// Entry form for the next set, prefilled from the last session.
///
/// Key it by the number of logged sets, so a new state (and a new
/// suggestion) replaces it after each logged set.
class SetEntryForm extends StatefulWidget {
  const SetEntryForm({
    super.key,
    required this.exercise,
    required this.onLogged,
  });

  final SessionExerciseWithSets exercise;
  final SetLoggedCallback onLogged;

  @override
  State<SetEntryForm> createState() => _SetEntryFormState();
}

class _SetEntryFormState extends State<SetEntryForm> {
  final _formKey = GlobalKey<FormBuilderState>();
  late final Future<SetSuggestion> _suggestion;

  SessionExercise get _target => widget.exercise.target;

  bool get _isDuration => _target.targetDurationSeconds != null;

  @override
  void initState() {
    super.initState();
    _suggestion = AppScope.of(context).sessions.suggestionFor(
      target: _target,
      workSetIndex: workSetCount(widget.exercise),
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
