import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';

/// `Giorno 1 — Gambe`, or only the name when the day has no focus.
String dayTitle(PlanDay day) =>
    day.focus.isEmpty ? day.name : '${day.name} — ${day.focus}';

/// Asks for the name and the muscle groups of a day. Returns the trimmed
/// `[name, focus]`, or null on cancel.
Future<List<String>?> showDayDialog(
  BuildContext context, {
  required String name,
  String focus = '',
}) async {
  final l10n = context.l10n;
  final values = await showTextInputDialog(
    context: context,
    title: l10n.plansDayDialogTitle,
    textFields: [
      DialogTextField(
        hintText: l10n.plansName,
        initialText: name,
        validator: (v) => (v ?? '').trim().isEmpty ? l10n.plansRequired : null,
      ),
      DialogTextField(hintText: l10n.plansDayFocus, initialText: focus),
    ],
  );
  return values?.map((v) => v.trim()).toList();
}

/// Changes the name and the muscle groups of [day].
Future<void> renameDay(BuildContext context, PlanDay day) async {
  final plans = AppScope.of(context).plans;
  final values = await showDayDialog(context, name: day.name, focus: day.focus);
  if (values == null) return;
  await plans.updateDay(day.copyWith(name: values[0], focus: values[1]));
}
