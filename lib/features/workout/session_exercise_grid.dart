import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../shared/widgets/muscle_badge.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import 'alternatives_sheet.dart';
import 'last_performance_summary.dart';
import 'session_exercise_parts.dart';

/// Cards layout of the active workout: a progress header, then a grid with
/// one card per exercise. The card of the next exercise to do has a
/// colored border.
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

  static const _maxCardWidth = 200.0;
  static const _spacing = 8.0;
  static const _padding = 12.0;

  /// Height of the card text at the normal text size: two lines of name,
  /// the badge row with the progress ring and one line of target. It scales
  /// with the text size.
  static const _textHeight = 80.0;

  /// Outer padding and the gaps between the rows. They do not scale.
  static const _textPadding = 28.0;

  @override
  Widget build(BuildContext context) {
    final firstOpen = firstOpenExercise(exercises);
    return LayoutBuilder(
      builder: (context, constraints) => CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: SessionProgressHeader(exercises)),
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

  /// The card is a square image above the text, and the text part grows
  /// with the text size, so a bigger text does not overflow the card.
  SliverGridDelegate _gridDelegate(BuildContext context, double width) {
    final usableWidth = width - 2 * _padding;
    final columns = (usableWidth / (_maxCardWidth + _spacing)).ceil();
    final cardWidth = (usableWidth - _spacing * (columns - 1)) / columns;
    final detailsHeight =
        MediaQuery.textScalerOf(context).scale(_textHeight) + _textPadding;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisExtent: cardWidth + detailsHeight,
      mainAxisSpacing: _spacing,
      crossAxisSpacing: _spacing,
    );
  }

  Widget _card(BuildContext context, int index, {required bool highlighted}) {
    final item = exercises[index];
    final colors = Theme.of(context).colorScheme;
    return Card(
      // A swap keeps the row id, so the key also holds the exercise: the
      // progression icon then loads for the new exercise.
      key: ValueKey((item.target.id, item.target.exerciseId)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colors.primary, width: 2),
            )
          : null,
      child: InkWell(
        onTap: () => onOpen(index),
        onLongPress: () => showExerciseActionsSheet(
          context,
          item.exercise,
          onReplace: replaceActionFor(context, item),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ExerciseThumbnail.fill(item.exercise),
            ),
            Expanded(child: _details(context, item)),
          ],
        ),
      ),
    );
  }

  /// The name takes the free space, so the badge row and the target line
  /// sit at the same height in every card, with one or two name lines.
  Widget _details(BuildContext context, SessionExerciseWithSets item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              item.exercise.name,
              style: textTheme.titleSmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(
                child: MuscleBadge(
                  muscle: item.exercise.primaryMuscle,
                  compact: true,
                ),
              ),
              const Spacer(),
              ReadyToIncreaseIcon(item.target),
              exerciseProgress(item, compact: true),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            exerciseTargetLine(context, item.target),
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
