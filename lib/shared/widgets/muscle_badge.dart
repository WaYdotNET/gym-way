import 'package:flutter/material.dart';

import '../../features/exercises/labels.dart';
import '../../l10n/l10n.dart';
import '../../theme/muscle_colors.dart';

/// A small colored chip that names the primary muscle of an exercise.
/// Color alone never carries the meaning: the label is always shown.
class MuscleBadge extends StatelessWidget {
  const MuscleBadge({super.key, required this.muscle, this.compact = false});

  /// Raw catalog muscle key, for example `middle back`.
  final String? muscle;

  /// Smaller padding and text for dense layouts like grid cards.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (muscle == null) return const SizedBox.shrink();
    final color = MuscleColors.getMuscleColor(muscle);
    final label = compact
        ? Text(
            muscleLabel(context.l10n, muscle),
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          )
        : Text(
            muscleLabel(context.l10n, muscle),
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: label,
    );
  }
}