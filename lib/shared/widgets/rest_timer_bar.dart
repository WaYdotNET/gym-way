import 'package:flutter/material.dart';

import '../../features/workout/rest_countdown.dart';
import '../../l10n/l10n.dart';

/// The running rest at the bottom of the set panel: label, countdown,
/// progress line and a skip button. Presentation only: the time comes from
/// [RestCountdown] and the skip goes to the app timer through [onSkip].
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({
    super.key,
    required this.left,
    required this.total,
    required this.onSkip,
  });

  final Duration left;
  final Duration total;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(child: _countdown(context)),
            const SizedBox(width: 8),
            _skipButton(context),
          ],
        ),
      ),
    );
  }

  Widget _countdown(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.workoutRestLabel, style: theme.textTheme.labelMedium),
        Text(
          formatCountdown(left),
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(value: _fraction, minHeight: 4),
        ),
      ],
    );
  }

  /// The fraction of the rest still to run; a zero total shows an empty line.
  double get _fraction {
    final totalMs = total.inMilliseconds;
    if (totalMs == 0) return 0;
    return (left.inMilliseconds / totalMs).clamp(0, 1).toDouble();
  }

  Widget _skipButton(BuildContext context) {
    return IconButton.filled(
      iconSize: 28,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      tooltip: context.l10n.workoutSkipRest,
      onPressed: onSkip,
      icon: const Icon(Icons.fast_forward),
    );
  }
}
