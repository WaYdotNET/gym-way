import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../l10n/l10n.dart';

/// The RPE values on offer. Below 6 is not useful in a gym log.
const rpeChoices = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];

/// The longest note a set keeps: one short line, such as a machine setting.
const setNoteMaxLength = 80;

/// [text] followed by `· RPE 8,5` when [set] has an RPE.
String withRpe(AppLocalizations l10n, String text, SetLog set) {
  final rpe = set.rpe;
  if (rpe == null) return text;
  return '$text · ${l10n.setRpeValue(formatNumber(rpe))}';
}

/// Lets the user set or clear the RPE and the note of one logged set, then
/// saves them.
Future<void> showSetDetailsSheet(BuildContext context, SetLog set) async {
  final updated = await showModalBottomSheet<SetLog>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SetDetailsForm(set),
  );
  if (updated == null || !context.mounted) return;
  await AppScope.of(context).sessions.updateSet(updated);
}

class _SetDetailsForm extends StatefulWidget {
  const _SetDetailsForm(this.set);

  final SetLog set;

  @override
  State<_SetDetailsForm> createState() => _SetDetailsFormState();
}

class _SetDetailsFormState extends State<_SetDetailsForm> {
  late double? _rpe = widget.set.rpe;
  late final _note = TextEditingController(text: widget.set.note ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final insets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.setDetailsAction, style: textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(l10n.setRpeLabel, style: textTheme.titleSmall),
            Text(l10n.setRpeHelp, style: textTheme.bodySmall),
            const SizedBox(height: 8),
            _rpeChips(l10n),
            const SizedBox(height: 16),
            _noteField(l10n),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: Text(l10n.setDetailsSave)),
          ],
        ),
      ),
    );
  }

  Widget _rpeChips(AppLocalizations l10n) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _rpeChip(null, l10n.setRpeNone),
        for (final rpe in rpeChoices) _rpeChip(rpe, formatNumber(rpe)),
      ],
    );
  }

  Widget _rpeChip(double? rpe, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _rpe == rpe,
      onSelected: (_) => setState(() => _rpe = rpe),
    );
  }

  Widget _noteField(AppLocalizations l10n) {
    return TextField(
      controller: _note,
      maxLength: setNoteMaxLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        labelText: l10n.setNoteLabel,
        hintText: l10n.setNoteHint,
        border: const OutlineInputBorder(),
      ),
      onSubmitted: (_) => _save(),
    );
  }

  /// A blank note is stored as no note.
  void _save() {
    final note = _note.text.trim();
    Navigator.pop(
      context,
      widget.set.copyWith(
        rpe: Value(_rpe),
        note: Value(note.isEmpty ? null : note),
      ),
    );
  }
}
