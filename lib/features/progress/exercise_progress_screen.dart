import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/stats.dart';
import '../../shared/widgets/muscle_badge.dart';

/// Max weight and volume of the last session, the change against the session
/// before, the all-time records, and a trend chart and the list of past
/// sessions for the chosen period.
class ExerciseProgressScreen extends StatefulWidget {
  const ExerciseProgressScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<ExerciseProgressScreen> createState() => _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState extends State<ExerciseProgressScreen> {
  late Future<List<ProgressPoint>> _points;
  bool _showMaxWeight = true;
  ProgressPeriod _period = ProgressPeriod.all;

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

  /// The summary and the records use every session, the chart and the
  /// session list only the sessions of [_period].
  Widget _content(BuildContext context, List<ProgressPoint> points) {
    final summary = _ProgressSummary(points);
    final records = exerciseRecords(points);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(context, summary),
        const SizedBox(height: 16),
        _StatCards(summary: summary),
        if (records != null) ...[
          const SizedBox(height: 12),
          _RecordsCard(records: records),
        ],
        const SizedBox(height: 24),
        _periodSelector(),
        const SizedBox(height: 16),
        ..._periodSection(context, _period.filter(points, DateTime.now())),
      ],
    );
  }

  /// The chart from two sessions on, then the sessions newest first. A
  /// period without sessions says so instead.
  List<Widget> _periodSection(
    BuildContext context,
    List<ProgressPoint> points,
  ) {
    if (points.isEmpty) {
      return [_note(context, context.l10n.progressPeriodEmpty)];
    }
    return [
      if (points.length >= 2)
        ..._trendSection(context, points)
      else
        _note(context, _singleSessionText()),
      const SizedBox(height: 24),
      _sectionTitle(context, context.l10n.progressRecentSessions),
      for (final point in points.reversed) _SessionTile(point: point),
    ];
  }

  String _singleSessionText() => _period == ProgressPeriod.all
      ? context.l10n.progressSingleSession
      : context.l10n.progressPeriodSingleSession;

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

  Widget _note(BuildContext context, String text) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.info_outline, size: 20, color: colors.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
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

  Widget _periodSelector() {
    final l10n = context.l10n;
    return SegmentedButton<ProgressPeriod>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: ProgressPeriod.month,
          label: Text(l10n.progressPeriodMonth),
        ),
        ButtonSegment(
          value: ProgressPeriod.threeMonths,
          label: Text(l10n.progressPeriodThreeMonths),
        ),
        ButtonSegment(
          value: ProgressPeriod.year,
          label: Text(l10n.progressPeriodYear),
        ),
        ButtonSegment(
          value: ProgressPeriod.all,
          label: Text(l10n.progressPeriodAll),
        ),
      ],
      selected: {_period},
      onSelectionChanged: (s) => setState(() => _period = s.first),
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
              reservedSize: 28,
              interval: _dayLabelInterval(spots.last.x),
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  DateFormat('dd/MM')
                      .format(first.add(Duration(days: value.round()))),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Whole days between the date labels, so at most about four labels fit
  /// under the chart and no date repeats.
  static double _dayLabelInterval(double spanDays) =>
      (spanDays / 4).ceilToDouble().clamp(1, double.infinity);
}

/// The last session, the one before it and the all-time max weight.
class _ProgressSummary {
  _ProgressSummary(List<ProgressPoint> points)
    : last = points.last,
      previous = points.length >= 2 ? points[points.length - 2] : null,
      recordKg = points
          .map((p) => p.maxWeightKg)
          .reduce((a, b) => a > b ? a : b);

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
                Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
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

/// The heaviest set with its best reps and date, and the estimated 1RM of
/// the best set, rounded to 0.5 kg.
class _RecordsCard extends StatelessWidget {
  const _RecordsCard({required this.records});

  final ExerciseRecords records;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final date = DateFormat('d MMM yyyy').format(records.maxWeightDate);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.military_tech_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.progressRecordsTitle,
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _RecordLine(
              label: l10n.progressRecordMaxWeight,
              value: formatWeight(records.maxWeightKg),
              detail: l10n.progressRecordMaxWeightDetail(
                records.repsAtMaxWeight,
                date,
              ),
            ),
            const SizedBox(height: 12),
            _RecordLine(
              label: l10n.progressRecordOneRepMax,
              value: formatWeight(roundToHalfKg(records.oneRepMaxKg)),
              detail: l10n.progressRecordOneRepMaxDetail,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordLine extends StatelessWidget {
  const _RecordLine({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: theme.textTheme.titleLarge),
      ],
    );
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
