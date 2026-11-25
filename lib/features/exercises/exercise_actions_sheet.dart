import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import 'description_editor.dart';
import 'labels.dart';
import 'rename_exercise.dart';

enum _ExerciseAction {
  replace,
  rename,
  description,
  camera,
  gallery,
  removePhoto,
  muscle,
}

/// Key of the "no muscle group" entry in [showMuscleSheet]; `null` is cancel.
const noMuscle = '';

/// Asks for a catalog muscle group. Returns [noMuscle] for "none" and `null`
/// when the user cancels.
Future<String?> showMuscleSheet(BuildContext context) {
  final l10n = context.l10n;
  final muscles = [...catalogMuscles]
    ..sort((a, b) => muscleLabel(l10n, a).compareTo(muscleLabel(l10n, b)));
  return showModalActionSheet<String>(
    context: context,
    title: l10n.exercisesMuscleGroup,
    actions: [
      for (final muscle in muscles)
        SheetAction(label: muscleLabel(l10n, muscle), key: muscle),
      SheetAction(label: l10n.exercisesNoMuscle, key: noMuscle),
    ],
  );
}

/// Rename, description, photo and muscle group actions for one exercise.
/// With [onReplace], the first action is `Sostituisci esercizio`, which
/// calls it.
Future<void> showExerciseActionsSheet(
  BuildContext context,
  Exercise exercise, {
  Future<void> Function()? onReplace,
}) async {
  final l10n = context.l10n;
  final action = await showModalActionSheet<_ExerciseAction>(
    context: context,
    // The actions do not fit a short screen, so the sheet scrolls.
    materialConfiguration: const MaterialModalActionSheetConfiguration(
      initialChildSize: 0.6,
      minChildSize: 0.3,
    ),
    title: exercise.name,
    actions: [
      if (onReplace != null)
        SheetAction(
          label: l10n.workoutReplaceExercise,
          key: _ExerciseAction.replace,
        ),
      SheetAction(label: l10n.exercisesRename, key: _ExerciseAction.rename),
      SheetAction(
        label: l10n.exerciseDescriptionEdit,
        key: _ExerciseAction.description,
      ),
      SheetAction(label: l10n.exercisesTakePhoto, key: _ExerciseAction.camera),
      SheetAction(
        label: l10n.exercisesPickFromGallery,
        key: _ExerciseAction.gallery,
      ),
      if (exercise.photoFile != null)
        SheetAction(
          label: l10n.exercisesRemovePhoto,
          key: _ExerciseAction.removePhoto,
          isDestructiveAction: true,
        ),
      SheetAction(
        label: l10n.exercisesMuscleGroup,
        key: _ExerciseAction.muscle,
      ),
    ],
  );
  if (action == null || !context.mounted) return;
  await switch (action) {
    _ExerciseAction.replace => onReplace!(),
    _ExerciseAction.rename => renameExercise(context, exercise),
    _ExerciseAction.description => editExerciseDescription(context, exercise),
    _ExerciseAction.camera => _pickPhoto(context, exercise, ImageSource.camera),
    _ExerciseAction.gallery => _pickPhoto(
      context,
      exercise,
      ImageSource.gallery,
    ),
    _ExerciseAction.removePhoto => _replacePhoto(context, exercise, null),
    _ExerciseAction.muscle => _changeMuscle(context, exercise),
  };
}

Future<void> _pickPhoto(
  BuildContext context,
  Exercise exercise,
  ImageSource source,
) async {
  final image = await ImagePicker().pickImage(
    source: source,
    maxWidth: 600,
    imageQuality: 80,
  );
  if (image == null || !context.mounted) return;
  final bytes = await image.readAsBytes();
  if (!context.mounted) return;
  final fileName = await AppScope.of(context).photos.save(bytes);
  if (!context.mounted) return;
  await _replacePhoto(context, exercise, fileName);
}

/// The old file is deleted only after the row points to the new one.
Future<void> _replacePhoto(
  BuildContext context,
  Exercise exercise,
  String? fileName,
) async {
  final scope = AppScope.of(context);
  await scope.plans.setExercisePhoto(exercise.id, fileName);
  final oldFile = exercise.photoFile;
  if (oldFile != null) await scope.photos.delete(oldFile);
}

Future<void> _changeMuscle(BuildContext context, Exercise exercise) async {
  final muscle = await showMuscleSheet(context);
  if (muscle == null || !context.mounted) return;
  await AppScope.of(context).plans
      .setExerciseMuscle(exercise.id, muscle == noMuscle ? null : muscle);
}
