import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import 'session_exercise_parts.dart';

/// Cards layout of the active workout: a grid with one card per exercise.
/// The card of the next exercise to do has a colored border.
class SessionExerciseGrid extends StatelessWidget {
  const SessionExerciseGrid({
    super.key,
    required this.exercises,
    required this.onOpen,
  });

  final List<SessionExerciseWithSets> exercises;

  /// Opens the exercise at this index in the focus view.
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final firstOpen = firstOpenExercise(exercises);
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        // Image (4:3) plus two lines of name, two of target and the badge.
        childAspectRatio: 0.72,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: exercises.length,
      itemBuilder: (context, index) =>
          _card(context, index, highlighted: index == firstOpen),
    );
  }

  Widget _card(BuildContext context, int index, {required bool highlighted}) {
    final item = exercises[index];
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: ValueKey(item.target.id),
      clipBehavior: Clip.antiAlias,
      shape: highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.primary, width: 3),
            )
          : null,
      child: InkWell(
        onTap: () => onOpen(index),
        onLongPress: () => showExerciseActionsSheet(context, item.exercise),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ExerciseThumbnail.fill(item.exercise),
            ),
            Expanded(child: _details(context, item)),
          ],
        ),
      ),
    );
  }

  Widget _details(BuildContext context, SessionExerciseWithSets item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.exercise.name,
            style: textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              exerciseTargetLine(context, item.target),
              style: textTheme.bodySmall,
              overflow: TextOverflow.fade,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: ExerciseProgressBadge(item),
          ),
        ],
      ),
    );
  }
}
