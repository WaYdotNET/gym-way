import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import '../exercises/labels.dart';
import 'session_exercise_parts.dart';


/// Cards layout of the active workout: a grid with one card per exercise.
/// The card of the next exercise to do has a colored border.
class SessionExerciseGrid extends StatelessWidget {
  const SessionExerciseGrid({
    super.key,
    required this.exercises,
    required this.onOpen,
    this.footer,
  });

  final List<SessionExerciseWithSets> exercises;

  /// Opens the exercise at this index in the focus view.
  final ValueChanged<int> onOpen;

  /// Shown full width after the cards, or nothing when `null`.
  final Widget? footer;

  static const _maxCardWidth = 220.0;
  static const _spacing = 4.0;
  static const _padding = 8.0;

  /// Height of the card text at the normal text size: two lines of name,
  /// two of target and the badge.
  static const _detailsHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    final firstOpen = firstOpenExercise(exercises);
    return LayoutBuilder(
      builder: (context, constraints) => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(_padding),
            sliver: SliverGrid.builder(
              gridDelegate: _gridDelegate(context, constraints.maxWidth),
              itemCount: exercises.length,
              itemBuilder: (context, index) =>
                  _card(context, index, highlighted: index == firstOpen),
            ),
          ),
          if (footer case final footer?) SliverToBoxAdapter(child: footer),
        ],
      ),
    );
  }

  /// The card is a 4:3 image above the text, and the text part grows with
  /// the text size, so a bigger text does not overflow the card.
  SliverGridDelegate _gridDelegate(BuildContext context, double width) {
    final usableWidth = width - 2 * _padding;
    final columns = (usableWidth / (_maxCardWidth + _spacing)).ceil();
    final cardWidth = (usableWidth - _spacing * (columns - 1)) / columns;
    final detailsHeight = MediaQuery.textScalerOf(context)
        .scale(_detailsHeight);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisExtent: cardWidth * 3 / 4 + detailsHeight,
      mainAxisSpacing: _spacing,
      crossAxisSpacing: _spacing,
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
          MuscleMap(muscle: item.exercise.primaryMuscle),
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
