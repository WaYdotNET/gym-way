import 'package:flutter/material.dart';

import '../../features/workout/rest_countdown.dart';
import '../../l10n/l10n.dart';

/// The rest at the bottom of the set panel: label, countdown, progress line,
/// a pause or resume button and a skip button. Presentation only: the time
/// comes from [RestCountdown] and the buttons go to the app timer.
///
/// A paused rest shows a pause icon and `In pausa` above a grey frozen
/// countdown, so the state does not rely on the color alone.
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({
    super.key,
    required this.left,
    required this.total,
    required this.paused,
    required this.onPause,
    required this.onResume,
    required this.onSkip,
  });

  final Duration left;
  final Duration total;
  final bool paused;
  final VoidCallback onPause;
  final VoidCallback onResume;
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
            _pauseButton(context),
            const SizedBox(width: 8),
            _skipButton(context),
          ],
        ),
      ),
    );
  }

  Widget _countdown(BuildContext context) {
    final theme = Theme.of(context);
    final timeColor = paused
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context),
        Text(
          formatCountdown(left),
          style: theme.textTheme.headlineSmall?.copyWith(
            color: timeColor,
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

  Widget _label(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    if (!paused) return Text(context.l10n.workoutRestLabel, style: style);
    return Row(
      children: [
        const Icon(Icons.pause, size: 16),
        const SizedBox(width: 4),
        Text(context.l10n.workoutRestPaused, style: style),
      ],
    );
  }

  /// The fraction of the rest still to run; a zero total shows an empty line.
  double get _fraction {
    final totalMs = total.inMilliseconds;
    if (totalMs == 0) return 0;
    return (left.inMilliseconds / totalMs).clamp(0, 1).toDouble();
  }

  Widget _pauseButton(BuildContext context) {
    final l10n = context.l10n;
    return IconButton.filledTonal(
      iconSize: 28,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      tooltip: paused ? l10n.workoutResumeRest : l10n.workoutPauseRest,
      onPressed: paused ? onResume : onPause,
      icon: Icon(paused ? Icons.play_arrow : Icons.pause),
    );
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
