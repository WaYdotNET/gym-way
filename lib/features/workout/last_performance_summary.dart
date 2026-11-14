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

/// The history of [target] under its target line, in up to three lines:
///
/// - `Ultima volta (dom 8 nov): 30×10 · 30×10`: the sets of the last
///   finished session with this exercise.
/// - `Peso aumentato a 30 kg il 3 nov (da 27,5) · 2 allenamenti a questo
///   peso`, or `30 kg da 4 allenamenti` when the weight never went up.
/// - `Oggi puoi salire a 32,5 kg: …` or `Resta a 30 kg finché non …`, with
///   an icon, from the progression rule.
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
            if (trend != null) Text(_weightText(context.l10n, trend)),
            if (trend != null) ?_readinessRow(context, trend),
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

  String _weightText(AppLocalizations l10n, WeightTrend trend) {
    final weight = formatWeight(trend.currentKg);
    final increase = trend.lastIncrease;
    if (increase == null) {
      return l10n.workoutWeightSteady(weight, trend.sessionsAtCurrent);
    }
    return l10n.workoutWeightIncreased(
      weight,
      DateFormat('d MMM').format(increase.date),
      formatNumber(increase.fromKg),
      trend.sessionsAtCurrent,
    );
  }

  /// The advice of the progression rule after an icon, so that it does not
  /// rely on color. Null when the rule has no target to check.
  Widget? _readinessRow(BuildContext context, WeightTrend trend) {
    final advice = _advice(context.l10n, trend);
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

  (IconData, String)? _advice(AppLocalizations l10n, WeightTrend trend) {
    return switch (trend.readiness) {
      ReadyToIncrease(:final nextKg, :final goal) => (
        Icons.trending_up,
        l10n.workoutWeightReady(formatWeight(nextKg), _goalText(goal)),
      ),
      HoldWeight(:final goal, :final lastReps) => (
        Icons.pause_circle_outline,
        l10n.workoutWeightHold(
          formatWeight(trend.currentKg),
          _goalText(goal),
          lastReps.map((reps) => '${reps ?? '—'}').join(' · '),
        ),
      ),
      UnknownReadiness() => null,
    };
  }

  static String _goalText(RepGoal goal) => '${goal.sets}×${goal.reps}';
}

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
