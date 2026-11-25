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
      ?_AdviceCard.of(context, trend),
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

/// `Consiglio per oggi`: the [weightAdvice] in large text with its icon,
/// and the reason under it.
class _AdviceCard extends StatelessWidget {
  const _AdviceCard({
    required this.icon,
    required this.advice,
    required this.reason,
  });

  /// The card for [trend]. Null when the progression rule has no target
  /// to check.
  static Widget? of(BuildContext context, WeightTrend trend) {
    final l10n = context.l10n;
    final advice = weightAdvice(l10n, trend);
    if (advice == null) return null;
    final (icon, text) = advice;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: _AdviceCard(
        icon: icon,
        advice: text,
        reason: _reason(l10n, trend.readiness),
      ),
    );
  }

  /// Why the top set of the last session leads to the advice. Empty for
  /// [UnknownReadiness], which has no card.
  static String _reason(AppLocalizations l10n, WeightReadiness readiness) {
    return switch (readiness) {
      ReadyToIncrease(:final topReps, :final topKg) => l10n.trendWhyTopReady(
        topReps,
        formatNumber(topKg),
      ),
      ConsolidateWeight(:final topKg, :final topReps) =>
        l10n.trendWhyTopConsolidate(formatNumber(topKg), topReps),
      HoldWeight(:final targetReps) => l10n.trendWhyTopHold(targetReps),
      Stalled(:final targetReps, :final workouts) => l10n.trendWhyTopStalled(
        targetReps,
        workouts,
      ),
      UnknownReadiness() => '',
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

/// `Andamento`: the current top set weight since when, its last increase,
/// and the last [_shownWorkouts] workouts.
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
          l10n.trendTopWeight(
            formatNumber(trend.currentKg),
            _since(l10n, trend.currentSince),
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
      return l10n.trendTopNeverIncreased(_since(l10n, history.last.date));
    }
    return l10n.trendTopLastIncrease(
      _shortDate(increase.date),
      formatNumber(increase.fromKg),
      formatNumber(increase.toKg),
    );
  }

  /// `dal 3 nov` or `dall'8 nov`.
  static String _since(AppLocalizations l10n, DateTime date) =>
      l10n.trendSince(sinceElision(date), _shortDate(date));

  static String _shortDate(DateTime date) => DateFormat('d MMM').format(date);
}

/// `mar 10 nov` over the sets, `32,5×10 → 30×10 · 30×9`, with an up arrow
/// when the top set weight went up in this workout.
class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow(this.entry);

  final WeightEntry entry;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE d MMM').format(entry.date);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(date),
      subtitle: Text(_setsText(entry)),
      trailing: entry.isIncrease ? _increaseMarker(context) : null,
    );
  }

  Widget _increaseMarker(BuildContext context) {
    return Icon(
      Icons.arrow_upward,
      color: Theme.of(context).colorScheme.primary,
      semanticLabel: context.l10n.trendTopIncreaseMarker,
    );
  }

  /// The top set, then an arrow and the other sets when there are any.
  static String _setsText(WeightEntry entry) {
    final top = _setText(entry.topSet);
    if (entry.otherSets.isEmpty) return top;
    final others = entry.otherSets.map(_setText).join(' · ');
    return '$top → $others';
  }

  static String _setText(SetLog set) =>
      formatSetShort(weightKg: set.weightKg, reps: set.reps);
}

/// `Come funziona`: the reverse pyramid with the weight [step], how often
/// to go up, and what to do on a stall.
class _Guidelines extends StatelessWidget {
  const _Guidelines(this.step);

  final double step;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paragraphs = [
      l10n.trendHowWarmUp,
      l10n.trendHowPyramid(formatNumber(step)),
      l10n.trendHowIncrease(formatNumber(step)),
      l10n.trendHowFrequency,
      l10n.trendHowLater,
      l10n.trendHowStall(stallWorkouts),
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
