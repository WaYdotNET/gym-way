import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import 'session_exercise_parts.dart';
import 'set_entry_form.dart';

/// List layout of the active workout: one expandable row per exercise. The
/// next exercise to do starts expanded.
class SessionExerciseList extends StatelessWidget {
  const SessionExerciseList({
    super.key,
    required this.exercises,
    required this.onSetLogged,
  });

  final List<SessionExerciseWithSets> exercises;
  final SetLoggedCallback onSetLogged;

  @override
  Widget build(BuildContext context) {
    final firstOpen = firstOpenExercise(exercises);
    return ListView.builder(
      itemCount: exercises.length,
      itemBuilder: (context, index) =>
          _exerciseTile(context, exercises[index], index == firstOpen),
    );
  }

  Widget _exerciseTile(
    BuildContext context,
    SessionExerciseWithSets item,
    bool expanded,
  ) {
    final description = item.exercise.description ?? '';
    return ExpansionTile(
      key: ValueKey(item.target.id),
      initiallyExpanded: expanded,
      leading: GestureDetector(
        onLongPress: () => showExerciseActionsSheet(context, item.exercise),
        child: ExerciseThumbnail(item.exercise),
      ),
      title: Text(item.exercise.name),
      subtitle: Text(exerciseTargetText(context, item.target)),
      trailing: ExerciseProgressBadge(item),
      children: [
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: ExerciseDescriptionRow(item.exercise),
          ),
        for (final set in item.sets) SetLogTile(set),
        SetEntryForm(
          key: ValueKey(item.sets.length),
          exercise: item,
          onLogged: onSetLogged,
        ),
      ],
    );
  }
}
