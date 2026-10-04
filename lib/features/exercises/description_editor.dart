import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';

/// Lets the user write how to do [exercise]. An empty text is kept, so the
/// catalog text does not come back.
Future<void> editExerciseDescription(
  BuildContext context,
  Exercise exercise,
) async {
  final plans = AppScope.of(context).plans;
  final values = await showTextInputDialog(
    context: context,
    title: exercise.name,
    textFields: [
      DialogTextField(
        hintText: context.l10n.exerciseDescriptionHint,
        initialText: exercise.description ?? '',
        maxLines: 8,
      ),
    ],
  );
  if (values == null) return;
  await plans.setExerciseDescription(exercise.id, values.single);
}

/// The description of an exercise with its edit button. Shows a hint when
/// the description is empty.
class ExerciseDescriptionRow extends StatelessWidget {
  const ExerciseDescriptionRow(this.exercise, {super.key});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = exercise.description ?? '';
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: text.isEmpty
                ? Text(
                    l10n.exerciseDescriptionAdd,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Text(text),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.edit_note),
          tooltip: l10n.exerciseDescriptionEdit,
          onPressed: () => editExerciseDescription(context, exercise),
        ),
      ],
    );
  }
}
