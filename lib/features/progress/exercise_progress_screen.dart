import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';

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
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _metricSelector(),
              const SizedBox(height: 16),
              if (points.isNotEmpty)
                SizedBox(height: 240, child: _chart(points)),
              for (final point in points.reversed) _pointTile(point),
            ],
          );
        },
      ),
    );
  }

  Widget _metricSelector() {
    return SegmentedButton<bool>(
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
            dotData: const FlDotData(show: true),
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

  Widget _pointTile(ProgressPoint point) {
    final number = NumberFormat('#,##0.##');
    final sets = point.workSets
        .map((s) => '${number.format(s.weightKg ?? 0)}×${s.reps ?? '—'}')
        .join(' · ');
    return ListTile(
      title: Text(DateFormat('EEE d MMM').format(point.date)),
      subtitle: Text(sets),
    );
  }
}
