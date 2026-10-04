import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import 'session_exercise_parts.dart';

/// List layout of the active workout: one expandable row per exercise. The
/// current exercise starts expanded.
class SessionExerciseList extends StatelessWidget {
  const SessionExerciseList({
    super.key,
    required this.exercises,
    required this.currentId,
    required this.onExpansionChanged,
  });

  final List<SessionExerciseWithSets> exercises;

  /// The session exercise of the set dock. A row rebuilt after a scroll
  /// starts expanded only when it is this one.
  final int? currentId;

  /// Called with the session exercise id when a row expands or collapses.
  final void Function(int id, bool expanded) onExpansionChanged;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: exercises.length,
      itemBuilder: (context, index) => _exerciseTile(context, exercises[index]),
    );
  }

  Widget _exerciseTile(BuildContext context, SessionExerciseWithSets item) {
    final description = item.exercise.description ?? '';
    final id = item.target.id;
    return ExpansionTile(
      key: ValueKey(id),
      initiallyExpanded: id == currentId,
      onExpansionChanged: (expanded) => onExpansionChanged(id, expanded),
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
      ],
    );
  }
}
