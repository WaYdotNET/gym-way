import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../features/exercises/exercise_thumbnail.dart';
import 'muscle_badge.dart';

/// One exercise of a workout in a row: a 56 dp thumbnail, the name, the
/// muscle badge, the target line and an optional trailing widget such as
/// the set progress. The caller formats [targetLine].
class ExerciseSummaryTile extends StatelessWidget {
  const ExerciseSummaryTile({
    super.key,
    required this.exercise,
    required this.targetLine,
    this.trailing,
    this.details,
    this.onThumbnailLongPress,
  });

  final Exercise exercise;

  /// `4x10 · rec 1' · scheda 30 kg`, with the notes on a new line.
  final String targetLine;

  /// Shown at the end of the row, aligned with the name.
  final Widget? trailing;

  /// Shown under the target line, for example the sets of the last time.
  final Widget? details;

  /// A long press on the thumbnail, for example to open the photo actions.
  final VoidCallback? onThumbnailLongPress;

  static const thumbnailSize = 56.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onLongPress: onThumbnailLongPress,
          child: ExerciseThumbnail(exercise, size: thumbnailSize),
        ),
        const SizedBox(width: 12),
        Expanded(child: _text(context)),
        if (trailing case final trailing?) ...[
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(top: 2), child: trailing),
        ],
      ],
    );
  }

  Widget _text(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          exercise.name,
          style: textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (exercise.primaryMuscle != null) ...[
          const SizedBox(height: 4),
          MuscleBadge(muscle: exercise.primaryMuscle),
        ],
        const SizedBox(height: 4),
        Text(
          targetLine,
          style: textTheme.bodySmall,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        ?details,
      ],
    );
  }
}
