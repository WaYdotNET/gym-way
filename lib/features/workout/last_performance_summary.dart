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

/// The history of [target] under its target line, in up to two lines:
///
/// - `Ultima volta (dom 8 nov): 30×10 · 30×10`: the sets of the last
///   finished session with this exercise.
/// - The [weightAdvice] of the progression rule, with its icon.
///
/// Nothing without a finished session.
class LastPerformanceSummary extends StatefulWidget {
  const LastPerformanceSummary(this.target, {super.key});

  final SessionExercise target;

  @override
  State<LastPerformanceSummary> createState() => _LastPerformanceSummaryState();
}

class _LastPerformanceSummaryState extends State<LastPerformanceSummary> {
  late final Future<(LastPerformance?, WeightTrend?)> _history = (
    AppScope.of(context).sessions.lastPerformance(
      exerciseId: widget.target.exerciseId,
      currentSessionId: widget.target.sessionId,
    ),
    _loadWeightTrend(context, widget.target),
  ).wait;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(LastPerformance?, WeightTrend?)>(
      future: _history,
      builder: (context, snapshot) {
        final (last, trend) = snapshot.data ?? (null, null);
        if (last == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_lastTimeText(context.l10n, last)),
            if (trend != null) ?_adviceRow(context, trend),
          ],
        );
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

  /// The advice after its icon, so that it does not rely on color. Null
  /// when the rule has no target to check.
  Widget? _adviceRow(BuildContext context, WeightTrend trend) {
    final advice = weightAdvice(context.l10n, trend);
    if (advice == null) return null;
    final (icon, text) = advice;
    return Row(
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 4),
        Flexible(child: Text(text)),
      ],
    );
  }
}

/// What the progression rule says to do today, with an icon: go up, hold
/// the weight, or go down after a plateau. Null when the rule has no
/// target to check.
(IconData, String)? weightAdvice(AppLocalizations l10n, WeightTrend trend) {
  final weight = formatWeight(trend.currentKg);
  return switch (trend.readiness) {
    ReadyToIncrease(:final nextKg, :final goal) => (
      Icons.trending_up,
      l10n.workoutWeightReady(formatWeight(nextKg), _goalText(goal)),
    ),
    HoldWeight(:final goal) => (
      Icons.pause_circle_outline,
      l10n.workoutWeightHold(weight, _goalText(goal)),
    ),
    Plateau(:final deloadKg) => (
      Icons.trending_down,
      l10n.workoutWeightPlateau(
        weight,
        trend.sessionsAtCurrent,
        formatWeight(deloadKg),
      ),
    ),
    UnknownReadiness() => null,
  };
}

String _goalText(RepGoal goal) => '${goal.sets}×${goal.reps}';

/// A trending up icon when the progression rule says that [target] can go
/// up in weight today, else nothing.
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
            semanticLabel: context.l10n.workoutReadyToIncrease,
          ),
        );
      },
    );
  }
}
