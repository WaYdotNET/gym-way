import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../shared/widgets/muscle_badge.dart';

/// Max weight and volume of the last session, the change against the session
/// before, a compact trend chart and the list of past sessions.
class ExerciseProgressScreen extends StatefulWidget {
  const ExerciseProgressScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<ExerciseProgressScreen> createState() => _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState extends State<ExerciseProgressScreen> {
  late Future<List<ProgressPoint>> _points;
  bool _showMaxWeight = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _points = AppScope.of(context).sessions.progressFor(widget.exercise.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise.name)),
      body: FutureBuilder<List<ProgressPoint>>(
        future: _points,
        builder: (context, snapshot) {
          final points = snapshot.data;
          if (points == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (points.isEmpty) return _emptyState(context);
          return _content(context, points);
        },
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.show_chart, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              context.l10n.progressExerciseEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<ProgressPoint> points) {
    final summary = _ProgressSummary(points);
    final hasTrend = points.length >= 2;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(context, summary),
        const SizedBox(height: 16),
        _StatCards(summary: summary),
        const SizedBox(height: 24),
        if (hasTrend) ..._trendSection(context, points),
        if (!hasTrend) _singleSessionNote(context),
        const SizedBox(height: 24),
        _sectionTitle(context, context.l10n.progressRecentSessions),
        for (final point in points.reversed) _SessionTile(point: point),
      ],
    );
  }

  Widget _header(BuildContext context, _ProgressSummary summary) {
    final date = DateFormat('d MMM yyyy').format(summary.last.date);
    return Row(
      children: [
        MuscleBadge(muscle: widget.exercise.primaryMuscle),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            context.l10n.progressLastSession(date),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _trendSection(BuildContext context, List<ProgressPoint> points) {
    return [
      _sectionTitle(context, context.l10n.progressTrend(points.length)),
      _metricSelector(),
      const SizedBox(height: 16),
      SizedBox(height: 220, child: _chart(points)),
    ];
  }

  Widget _singleSessionNote(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.info_outline, size: 20, color: colors.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n.progressSingleSession,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _metricSelector() {
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: true, label: Text(context.l10n.progressMaxWeight)),
        ButtonSegment(value: false, label: Text(context.l10n.progressVolume)),
      ],
      selected: {_showMaxWeight},
      onSelectionChanged: (s) => setState(() => _showMaxWeight = s.first),
    );
  }

  /// The x axis counts calendar days, so a session at 09:00 lands on its own
  /// day and not on the day before.
  Widget _chart(List<ProgressPoint> points) {
    final primary = Theme.of(context).colorScheme.primary;
    final first = calendarDay(points.first.date);
    final spots = [
      for (final p in points)
        FlSpot(
          calendarDay(p.date).difference(first).inDays.toDouble(),
          _showMaxWeight ? p.maxWeightKg : p.volumeKg,
        ),
    ];
    return LineChart(
      LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: primary,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: primary.withValues(alpha: 0.12),
            ),
          ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 44),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  DateFormat(
                    'dd/MM',
                  ).format(first.add(Duration(days: value.round()))),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The last session, the one before it and the all-time max weight.
class _ProgressSummary {
  _ProgressSummary(List<ProgressPoint> points)
    : last = points.last,
      previous = points.length >= 2 ? points[points.length - 2] : null,
      recordKg = points.map((p) => p.maxWeightKg).reduce(
        (a, b) => a > b ? a : b,
      );

  final ProgressPoint last;
  final ProgressPoint? previous;
  final double recordKg;

  /// Rounded percent change of [current] over [previous], or null when the
  /// previous session is missing or has no value to compare against.
  static int? deltaPercent(double current, double? previous) {
    if (previous == null || previous <= 0) return null;
    return ((current - previous) / previous * 100).round();
  }

  int? get maxWeightDelta =>
      deltaPercent(last.maxWeightKg, previous?.maxWeightKg);

  int? get volumeDelta => deltaPercent(last.volumeKg, previous?.volumeKg);

  /// The record line is only worth showing when it beats the last session.
  bool get showRecord => recordKg > last.maxWeightKg;
}

/// Two cards side by side: max weight and volume of the last session.
class _StatCards extends StatelessWidget {
  const _StatCards({required this.summary});

  final _ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.emoji_events_outlined,
            label: l10n.progressMaxWeight,
            value: formatWeight(summary.last.maxWeightKg),
            deltaPercent: summary.maxWeightDelta,
            footnote: summary.showRecord
                ? l10n.progressRecord(formatWeight(summary.recordKg))
                : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.layers_outlined,
            label: l10n.progressVolume,
            value: formatWeight(summary.last.volumeKg),
            deltaPercent: summary.volumeDelta,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.deltaPercent,
    this.footnote,
  });

  final IconData icon;
  final String label;
  final String value;
  final int? deltaPercent;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delta = deltaPercent;
    final footnote = this.footnote;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(label, style: theme.textTheme.labelLarge),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: theme.textTheme.titleLarge),
            if (delta != null) ...[
              const SizedBox(height: 4),
              _DeltaLine(percent: delta),
            ],
            if (footnote != null) ...[
              const SizedBox(height: 4),
              Text(
                footnote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// `+10% vs precedente` with an arrow, so the direction does not rely on the
/// color alone.
class _DeltaLine extends StatelessWidget {
  const _DeltaLine({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = _style(theme.colorScheme);
    final sign = percent > 0 ? '+' : '';
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            context.l10n.progressDeltaVsPrevious('$sign$percent%'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  (IconData, Color) _style(ColorScheme colors) {
    if (percent > 0) return (Icons.trending_up, Colors.green.shade700);
    if (percent < 0) return (Icons.trending_down, colors.error);
    return (Icons.trending_flat, colors.onSurfaceVariant);
  }
}

/// One past session: date, its sets, volume and set count.
class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.point});

  final ProgressPoint point;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sets = point.workSets
        .map((s) => formatSetShort(weightKg: s.weightKg, reps: s.reps))
        .join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(DateFormat('EEE d MMM yyyy').format(point.date)),
      subtitle: Text(sets),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatWeight(point.volumeKg), style: theme.textTheme.bodyMedium),
          Text(
            context.l10n.progressSetCount(point.workSets.length),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
