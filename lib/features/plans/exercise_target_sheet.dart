import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../exercises/exercise_thumbnail.dart';
import 'rest_picker.dart';

Future<void> showExerciseTargetSheet(
  BuildContext context, {
  required int dayId,
  PlanExerciseWithName? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ExerciseTargetForm(dayId: dayId, existing: existing),
  );
}

class _ExerciseTargetForm extends StatefulWidget {
  const _ExerciseTargetForm({required this.dayId, this.existing});

  final int dayId;
  final PlanExerciseWithName? existing;

  @override
  State<_ExerciseTargetForm> createState() => _ExerciseTargetFormState();
}

class _ExerciseTargetFormState extends State<_ExerciseTargetForm> {
  final _formKey = GlobalKey<FormBuilderState>();
  late String _kind = widget.existing?.target.targetDurationSeconds == null
      ? 'reps'
      : 'duration';

  /// A rest outside the presets, shown as its own chip once chosen.
  late int? _customRest = _initialCustomRest();

  int? _initialCustomRest() {
    final rest = widget.existing?.target.restSeconds;
    return rest == null || restPresets.contains(rest) ? null : rest;
  }

  Map<String, dynamic> _initialValues() {
    final t = widget.existing?.target;
    final duration = t?.targetDurationSeconds;
    return {
      'exercise': widget.existing?.exercise,
      'kind': _kind,
      'sets': t?.targetSets?.toString() ?? '',
      'reps': t?.targetReps?.toString() ?? '',
      'minutes': duration == null ? '' : (duration ~/ 60).toString(),
      'rest': t?.restSeconds,
      'weight': t?.targetWeightKg == null
          ? ''
          : formatWeight(t!.targetWeightKg).replaceAll(' kg', ''),
      'notes': t?.notes ?? '',
    };
  }

  List<int?> _restValues() => [
    null,
    ...restPresets,
    if (_customRest != null) _customRest,
  ];

  Future<void> _pickCustomRest(FormFieldState<int?> field) async {
    final seconds = await showCustomRestDialog(context, initial: field.value);
    if (seconds == null || !mounted) return;
    if (!restPresets.contains(seconds)) setState(() => _customRest = seconds);
    field.didChange(seconds);
  }

  static FormFieldValidator<String> _optionalPositiveInt() =>
      FormBuilderValidators.compose([
        FormBuilderValidators.integer(checkNullOrEmpty: false),
        FormBuilderValidators.min(1, checkNullOrEmpty: false),
      ]);

  String? _validateWeight(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    final kg = parseWeight(value);
    if (kg == null || kg < 0 || kg > 500) {
      return context.l10n.plansInvalidWeight;
    }
    return null;
  }

  static int? _int(dynamic value) =>
      int.tryParse((value as String? ?? '').trim());

  ExerciseTarget _toTarget(Map<String, dynamic> v) {
    final isReps = v['kind'] == 'reps';
    final minutes = _int(v['minutes']);
    return ExerciseTarget(
      sets: isReps ? _int(v['sets']) : null,
      reps: isReps ? _int(v['reps']) : null,
      durationSeconds: isReps || minutes == null ? null : minutes * 60,
      restSeconds: v['rest'] as int?,
      weightKg: parseWeight(v['weight'] as String?),
      notes: (v['notes'] as String? ?? '').trim(),
    );
  }

  Future<void> _save() async {
    final form = _formKey.currentState!;
    if (!form.saveAndValidate()) return;
    final values = form.value;
    await AppScope.of(context).plans.savePlanExercise(
      dayId: widget.dayId,
      id: widget.existing?.target.id,
      exerciseId: (values['exercise'] as Exercise).id,
      target: _toTarget(values),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
      child: FormBuilder(
        key: _formKey,
        initialValue: _initialValues(),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _exerciseField(),
              FormBuilderChoiceChips<String>(
                name: 'kind',
                decoration: const InputDecoration(border: InputBorder.none),
                validator: FormBuilderValidators.required(),
                onChanged: (value) {
                  if (value != null) setState(() => _kind = value);
                },
                options: [
                  FormBuilderChipOption(
                    value: 'reps',
                    child: Text(context.l10n.plansKindReps),
                  ),
                  FormBuilderChipOption(
                    value: 'duration',
                    child: Text(context.l10n.plansKindDuration),
                  ),
                ],
              ),
              ..._targetFields(),
              _restField(),
              FormBuilderTextField(
                name: 'weight',
                decoration: InputDecoration(
                  labelText: context.l10n.plansTargetWeight,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _validateWeight,
              ),
              FormBuilderTextField(
                name: 'notes',
                decoration: InputDecoration(labelText: context.l10n.plansNotes),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _save,
                child: Text(context.l10n.plansSave),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _targetFields() {
    if (_kind == 'duration') {
      return [_numberField('minutes', context.l10n.plansMinutes)];
    }
    return [
      _numberField('sets', context.l10n.plansSets),
      _numberField('reps', context.l10n.plansReps),
    ];
  }

  Widget _restField() {
    return FormBuilderField<int?>(
      name: 'rest',
      builder: (field) => InputDecorator(
        decoration: InputDecoration(labelText: context.l10n.plansRest),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final seconds in _restValues())
              ChoiceChip(
                label: Text(formatRest(seconds)),
                selected: field.value == seconds,
                onSelected: (_) => field.didChange(seconds),
              ),
            ActionChip(
              label: Text(context.l10n.restCustom),
              onPressed: () => _pickCustomRest(field),
            ),
          ],
        ),
      ),
    );
  }

  Widget _exerciseField() {
    return FormBuilderField<Exercise>(
      name: 'exercise',
      validator: FormBuilderValidators.required(),
      builder: (field) {
        final exercise = field.value;
        return InputDecorator(
          decoration: InputDecoration(
            labelText: context.l10n.plansExercise,
            errorText: field.errorText,
            border: InputBorder.none,
          ),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: exercise == null
                ? const Icon(Icons.add)
                : ExerciseThumbnail(exercise),
            title: Text(exercise?.name ?? context.l10n.exercisesPick),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final picked = await pickExercise(context);
              if (picked != null) field.didChange(picked);
            },
          ),
        );
      },
    );
  }

  Widget _numberField(String name, String label) {
    return FormBuilderTextField(
      name: name,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      validator: _optionalPositiveInt(),
    );
  }
}
