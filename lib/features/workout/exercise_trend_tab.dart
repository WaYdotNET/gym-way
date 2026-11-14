import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/weight_trend.dart';
import '../../l10n/l10n.dart';
import 'last_performance_summary.dart';

/// The finished workouts that the trend list shows, newest first.
const _shownWorkouts = 8;

/// The Andamento tab: the advice for today, the weight trend with the last
/// workouts, and the progression guidelines. It only informs: the user
/// types the weight in the Serie tab.
class ExerciseTrendTab extends StatefulWidget {
  const ExerciseTrendTab(this.target, {super.key});

  final SessionExercise target;

  @override
  State<ExerciseTrendTab> createState() => _ExerciseTrendTabState();
}

/// Kept alive so the scroll position survives a visit to another tab.
class _ExerciseTrendTabState extends State<ExerciseTrendTab>
    with AutomaticKeepAliveClientMixin {
  late final Future<List<ExerciseSession>> _sessions = AppScope.of(context)
      .sessions
      .exerciseSessions(widget.target);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ValueListenableBuilder<double>(
      valueListenable: AppScope.of(context).settings.weightStep,
      builder: (context, step, _) => FutureBuilder<List<ExerciseSession>>(
        future: _sessions,
        builder: (context, snapshot) {
          final sessions = snapshot.data;
          if (sessions == null) return const SizedBox.shrink();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: _sections(context, sessions, step),
          );
        },
      ),
    );
  }

  /// The advice and the trend of [sessions] with the weight [step], or the
  /// empty state, then the guidelines.
  List<Widget> _sections(
    BuildContext context,
    List<ExerciseSession> sessions,
    double step,
  ) {
    final trend = weightTrendOf(
      sessions,
      target: widget.target,
      weightStep: step,
    );
    final history = weightHistoryOf(sessions);
    final guidelines = _Guidelines(step);
    if (trend == null) {
      return [Text(context.l10n.trendEmpty), const _Gap(), guidelines];
    }
    return [
      ?_AdviceCard.of(context, trend, history.first.reps),
      _TrendHistory(trend: trend, history: history),
      const _Gap(),
      guidelines,
    ];
  }
}

/// The vertical space between two sections.
class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 24);
}

/// `10 · 9 · 8`, with `—` for a set without reps.
String _repsText(List<int?> reps) =>
    reps.map((count) => '${count ?? '—'}').join(' · ');

/// `Consiglio per oggi`: the [weightAdvice] in large text with its icon,
/// and the reason under it.
class _AdviceCard extends StatelessWidget {
  const _AdviceCard({
    required this.icon,
    required this.advice,
    required this.reason,
  });

  /// The card for [trend], whose latest session has [lastReps]. Null when
  /// the progression rule has no target to check.
  static Widget? of(
    BuildContext context,
    WeightTrend trend,
    List<int?> lastReps,
  ) {
    final l10n = context.l10n;
    final advice = weightAdvice(l10n, trend);
    if (advice == null) return null;
    final (icon, text) = advice;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: _AdviceCard(
        icon: icon,
        advice: text,
        reason: _reason(l10n, trend.readiness, _repsText(lastReps)),
      ),
    );
  }

  static String _reason(
    AppLocalizations l10n,
    WeightReadiness readiness,
    String reps,
  ) {
    return switch (readiness) {
      ReadyToIncrease() => l10n.trendWhyReady(reps),
      Plateau() => l10n.trendWhyPlateau(reps, plateauSessions),
      HoldWeight() || UnknownReadiness() => l10n.trendWhyHold(reps),
    };
  }

  final IconData icon;
  final String advice;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.trendAdviceTitle,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 28, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(advice, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(reason, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// `Andamento`: the current weight since when, the last increase, and the
/// last [_shownWorkouts] workouts.
class _TrendHistory extends StatelessWidget {
  const _TrendHistory({required this.trend, required this.history});

  final WeightTrend trend;

  /// The workouts with a weight, newest first.
  final List<WeightEntry> history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.trendHistoryTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          l10n.trendCurrentWeight(
            formatWeight(trend.currentKg),
            _shortDate(trend.currentSince),
            trend.sessionsAtCurrent,
          ),
        ),
        Text(_increaseText(l10n)),
        const SizedBox(height: 8),
        for (final entry in history.take(_shownWorkouts)) _WorkoutRow(entry),
      ],
    );
  }

  /// The last increase, or since when the weight never went up.
  String _increaseText(AppLocalizations l10n) {
    final increase = trend.lastIncrease;
    if (increase == null) {
      return l10n.trendNeverIncreased(_shortDate(history.last.date));
    }
    return l10n.trendLastIncrease(
      _shortDate(increase.date),
      formatNumber(increase.fromKg),
      formatWeight(increase.toKg),
    );
  }

  static String _shortDate(DateTime date) => DateFormat('d MMM').format(date);
}

/// `mar 10 nov · 30 kg` over the reps, with an up arrow when the weight
/// went up in this workout.
class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow(this.entry);

  final WeightEntry entry;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE d MMM').format(entry.date);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text('$date · ${formatWeight(entry.workKg)}'),
      subtitle: Text(_repsText(entry.reps)),
      trailing: entry.isIncrease ? _increaseMarker(context) : null,
    );
  }

  Widget _increaseMarker(BuildContext context) {
    return Icon(
      Icons.arrow_upward,
      color: Theme.of(context).colorScheme.primary,
      semanticLabel: context.l10n.trendIncreaseMarker,
    );
  }
}

/// `Come funziona`: the double progression rule with the weight [step],
/// how often to go up, and what to do on a plateau.
class _Guidelines extends StatelessWidget {
  const _Guidelines(this.step);

  final double step;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paragraphs = [
      l10n.trendHowRule(formatNumber(step)),
      l10n.trendHowFrequency,
      l10n.trendHowLater,
      l10n.trendHowPlateau(plateauSessions),
      l10n.trendHowDisclaimer,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.trendHowTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(paragraph),
          ),
      ],
    );
  }
}
