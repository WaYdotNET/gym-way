import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../domain/format.dart';
import '../../l10n/l10n.dart';

/// The rests of the paper plan, offered before a custom rest.
const restPresets = <int>[45, 60, 90, 120];

/// Asks for a rest in seconds or `m:ss`. Returns null on cancel.
Future<int?> showCustomRestDialog(BuildContext context, {int? initial}) async {
  final l10n = context.l10n;
  final values = await showTextInputDialog(
    context: context,
    title: l10n.restCustomTitle,
    textFields: [
      DialogTextField(
        hintText: l10n.restCustomHint,
        initialText: initial?.toString(),
        // The datetime keyboard has the digits and `:`.
        keyboardType: TextInputType.datetime,
        validator: (text) =>
            parseRest(text ?? '') == null ? l10n.restInvalid : null,
      ),
    ],
  );
  if (values == null) return null;
  return parseRest(values.first);
}

/// The rest chosen in [showRestSheet]: [seconds] is null for no rest.
typedef RestChoice = ({int? seconds});

const _noRestKey = 0;
const _customKey = -1;

/// Offers the presets, a custom rest and no rest. Returns null on cancel.
Future<RestChoice?> showRestSheet(BuildContext context, {int? current}) async {
  final l10n = context.l10n;
  final key = await showModalActionSheet<int>(
    context: context,
    title: l10n.workoutChangeRest,
    // Scrolls, so the seven actions also fit a phone in landscape.
    materialConfiguration: const MaterialModalActionSheetConfiguration(),
    actions: [
      for (final seconds in restPresets)
        SheetAction(key: seconds, label: formatRest(seconds)),
      SheetAction(key: _customKey, label: l10n.restCustom),
      SheetAction(key: _noRestKey, label: l10n.restNone),
    ],
  );
  if (key == null || !context.mounted) return null;
  if (key == _noRestKey) return (seconds: null);
  if (key != _customKey) return (seconds: key);
  final custom = await showCustomRestDialog(context, initial: current);
  return custom == null ? null : (seconds: custom);
}
