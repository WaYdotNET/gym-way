import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/weight_trend.dart';
import '../../l10n/l10n.dart';

/// The weight trend of [target], with the weight step of the settings.
Future<WeightTrend?> _loadWeightTrend(
  BuildContext context,
  SessionExercise target,
) {
  final scope = AppScope.of(context);
  return scope.sessions.weightTrend(
    target: target,
    weightStep: scope.settings.weightStep.value,
  );
}

/// `Ultima volta (dom 8 nov): 30×10 · 30×10`: the sets of the last finished
/// session with [target]. Nothing without a finished session.
class LastPerformanceSummary extends StatefulWidget {
  const LastPerformanceSummary(this.target, {super.key});

  final SessionExercise target;

  @override
  State<LastPerformanceSummary> createState() => _LastPerformanceSummaryState();
}

class _LastPerformanceSummaryState extends State<LastPerformanceSummary> {
  late final Future<LastPerformance?> _last = AppScope.of(context).sessions
      .lastPerformance(
        exerciseId: widget.target.exerciseId,
        currentSessionId: widget.target.sessionId,
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LastPerformance?>(
      future: _last,
      builder: (context, snapshot) {
        final last = snapshot.data;
        if (last == null) return const SizedBox.shrink();
        return Text(_lastTimeText(context.l10n, last));
      },
    );
  }

  String _lastTimeText(AppLocalizations l10n, LastPerformance last) {
    final sets = last.sets
        .map(
          (s) => formatSetShort(
            weightKg: s.weightKg,
            reps: s.reps,
            durationSeconds: s.durationSeconds,
          ),
        )
        .join(' · ');
    final date = DateFormat('EEE d MMM').format(last.date);
    return l10n.workoutLastTime(date, sets);
  }
}

/// The [weightAdvice] for the first set of [target] in a tinted box, with
/// its icon so that it does not rely on color. It sits under the set rows,
/// next to the fields where the weight goes. Nothing when the rule has no
/// target to check.
class WeightAdviceBanner extends StatefulWidget {
  const WeightAdviceBanner(this.target, {super.key});

  final SessionExercise target;

  @override
  State<WeightAdviceBanner> createState() => _WeightAdviceBannerState();
}

class _WeightAdviceBannerState extends State<WeightAdviceBanner> {
  late final Future<WeightTrend?> _trend = _loadWeightTrend(
    context,
    widget.target,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeightTrend?>(
      future: _trend,
      builder: (context, snapshot) {
        final trend = snapshot.data;
        final advice = trend == null ? null : weightAdvice(context.l10n, trend);
        if (advice == null) return const SizedBox.shrink();
        return _box(context, advice);
      },
    );
  }

  Widget _box(BuildContext context, (IconData, String) advice) {
    final (icon, text) = advice;
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: colors.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the progression rule says about the first set today, with an icon:
/// go up, hold the weight, or hold it after a stall. Null when the rule
/// has no target to check.
(IconData, String)? weightAdvice(AppLocalizations l10n, WeightTrend trend) {
  return switch (trend.readiness) {
    ReadyToIncrease(:final nextKg, :final topKg, :final topReps) => (
      Icons.trending_up,
      l10n.workoutTopReady(formatNumber(nextKg), formatNumber(topKg), topReps),
    ),
    HoldWeight(:final topKg, :final topReps, :final targetReps) => (
      Icons.pause_circle_outline,
      l10n.workoutTopHold(formatNumber(topKg), targetReps, topReps),
    ),
    Stalled(:final topKg, :final workouts) => (
      Icons.flag_outlined,
      l10n.workoutTopStalled(formatNumber(topKg), workouts),
    ),
    UnknownReadiness() => null,
  };
}

/// A trending up icon when the progression rule says that the first set
/// of [target] can go up in weight today, else nothing.
class ReadyToIncreaseIcon extends StatefulWidget {
  const ReadyToIncreaseIcon(this.target, {super.key});

  final SessionExercise target;

  @override
  State<ReadyToIncreaseIcon> createState() => _ReadyToIncreaseIconState();
}

class _ReadyToIncreaseIconState extends State<ReadyToIncreaseIcon> {
  late final Future<WeightTrend?> _trend = _loadWeightTrend(
    context,
    widget.target,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeightTrend?>(
      future: _trend,
      builder: (context, snapshot) {
        final readiness = snapshot.data?.readiness;
        if (readiness is! ReadyToIncrease) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Icon(
            Icons.trending_up,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
            semanticLabel: context.l10n.workoutTopReadyToIncrease,
          ),
        );
      },
    );
  }
}
