import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../data/plan_repository.dart';
import '../../l10n/l10n.dart';

/// How long an exercise name can be.
const exerciseNameMaxLength = 60;

/// Asks for a new name for [exercise] and stores it. A name that another
/// exercise already has keeps the old name and shows a message.
Future<void> renameExercise(BuildContext context, Exercise exercise) async {
  final l10n = context.l10n;
  final values = await showTextInputDialog(
    context: context,
    title: l10n.exercisesRename,
    textFields: [
      DialogTextField(
        initialText: exercise.name,
        hintText: l10n.exercisesNameHint,
        maxLength: exerciseNameMaxLength,
        validator: (value) =>
            (value ?? '').trim().isEmpty ? l10n.exercisesNameRequired : null,
      ),
    ],
  );
  if (values == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final result = await AppScope.of(context).plans
      .renameExercise(exercise.id, values.single);
  if (result == RenameResult.nameTaken) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.exercisesNameTaken)));
  }
}
