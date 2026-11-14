import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../l10n/l10n.dart';
import 'set_details_sheet.dart';

enum _SetAction { edit, details, delete }

/// Lets the user edit, annotate or delete one logged set.
Future<void> showSetEditSheet(BuildContext context, SetLog set) async {
  final l10n = context.l10n;
  final action = await showModalActionSheet<_SetAction>(
    context: context,
    actions: [
      SheetAction(
        label: l10n.setEditAction,
        key: _SetAction.edit,
        icon: Icons.edit,
      ),
      SheetAction(
        label: l10n.setDetailsAction,
        key: _SetAction.details,
        icon: Icons.speed,
      ),
      SheetAction(
        label: l10n.setDeleteAction,
        key: _SetAction.delete,
        icon: Icons.delete,
        isDestructiveAction: true,
      ),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _SetAction.edit:
      await _editSet(context, set);
    case _SetAction.details:
      await showSetDetailsSheet(context, set);
    case _SetAction.delete:
      await _deleteSet(context, set);
  }
}

Future<void> _editSet(BuildContext context, SetLog set) async {
  final updated = set.durationSeconds == null
      ? await _promptWeightSet(context, set)
      : await _promptDurationSet(context, set);
  if (updated == null || !context.mounted) return;
  await AppScope.of(context).sessions.updateSet(updated);
}

Future<SetLog?> _promptWeightSet(BuildContext context, SetLog set) async {
  final l10n = context.l10n;
  final weight = set.weightKg;
  final values = await showTextInputDialog(
    context: context,
    title: l10n.setEditAction,
    textFields: [
      DialogTextField(
        hintText: l10n.setWeightLabel,
        initialText: weight == null ? '' : formatNumber(weight),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (text) => isValidWeight(text) ? null : l10n.setInvalidWeight,
      ),
      DialogTextField(
        hintText: l10n.setRepsLabel,
        initialText: set.reps?.toString() ?? '',
        keyboardType: TextInputType.number,
        validator: (text) =>
            _parseInRange(text, 200) == null ? l10n.setInvalidNumber : null,
      ),
    ],
  );
  if (values == null) return null;
  return set.copyWith(
    weightKg: Value(parseWeight(values[0])),
    reps: Value(_parseInRange(values[1], 200)),
  );
}

Future<SetLog?> _promptDurationSet(BuildContext context, SetLog set) async {
  final l10n = context.l10n;
  final values = await showTextInputDialog(
    context: context,
    title: l10n.setEditAction,
    textFields: [
      DialogTextField(
        hintText: l10n.setMinutesLabel,
        initialText: '${set.durationSeconds! ~/ 60}',
        keyboardType: TextInputType.number,
        validator: (text) =>
            _parseInRange(text, 300) == null ? l10n.setInvalidNumber : null,
      ),
    ],
  );
  if (values == null) return null;
  return set.copyWith(
    durationSeconds: Value(_parseInRange(values.single, 300)! * 60),
  );
}

Future<void> _deleteSet(BuildContext context, SetLog set) async {
  final result = await showOkCancelAlertDialog(
    context: context,
    title: context.l10n.setDeleteConfirm,
    isDestructiveAction: true,
  );
  if (result != OkCancelResult.ok || !context.mounted) return;
  await AppScope.of(context).sessions.deleteSet(set.id);
}

/// Parses a whole number in 1..[max], else null.
int? _parseInRange(String? text, int max) {
  final value = int.tryParse(text?.trim() ?? '');
  if (value == null || value < 1 || value > max) return null;
  return value;
}
