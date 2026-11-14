import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../data/session_summary_repository.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/session_summary.dart';
import '../../l10n/l10n.dart';

/// The totals of a workout and the records that it beats, at the top of
/// the workout detail.
class WorkoutSummaryCard extends StatefulWidget {
  const WorkoutSummaryCard({
    super.key,
    required this.session,
    required this.exercises,
  });

  final WorkoutSession session;
  final List<SessionExerciseWithSets> exercises;

  @override
  State<WorkoutSummaryCard> createState() => _WorkoutSummaryCardState();
}

class _WorkoutSummaryCardState extends State<WorkoutSummaryCard> {
  late SessionSummaryRepository _repository;
  Future<List<DayRecord>?>? _records;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repository = SessionSummaryRepository(AppScope.of(context).db);
    _records ??= _loadRecords();
  }

  /// The detail streams new lists when a set changes, and a new session
  /// when its date moves: both can change the records.
  @override
  void didUpdateWidget(WorkoutSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.session != widget.session ||
        oldWidget.exercises != widget.exercises;
    if (changed) _records = _loadRecords();
  }

  Future<List<DayRecord>?> _loadRecords() async {
    final comparisons = await _repository.comparisonsFor(
      widget.session,
      widget.exercises,
    );
    return recordsOfTheDay(comparisons);
  }

  @override
  Widget build(BuildContext context) {
    final summary = summarizeWorkout(widget.session, widget.exercises);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryFacts(summary: summary),
            FutureBuilder<List<DayRecord>?>(
              future: _records,
              builder: (context, snapshot) =>
                  _RecordLines(records: snapshot.data),
            ),
          ],
        ),
      ),
    );
  }
}

/// Duration, sets, volume and exercises done. A value that the workout
/// cannot give, such as the duration of an open workout, is left out.
class _SummaryFacts extends StatelessWidget {
  const _SummaryFacts({required this.summary});

  final WorkoutSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = summary.duration;
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        if (duration != null)
          _Fact(
            icon: Icons.timer_outlined,
            text: l10n.summaryDuration(formatWorkoutDuration(duration)),
          ),
        _Fact(
          icon: Icons.repeat,
          text: l10n.summaryWorkSets(summary.workSetCount),
        ),
        if (summary.volumeKg > 0)
          _Fact(
            icon: Icons.fitness_center,
            text: l10n.summaryVolume(formatWeight(summary.volumeKg)),
          ),
        if (summary.exercisesTotal > 0)
          _Fact(
            icon: Icons.checklist,
            text: l10n.summaryExercises(
              summary.exercisesDone,
              summary.exercisesTotal,
            ),
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Text(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// One line with a trophy for each record, or `Nessun record oggi`.
/// Nothing while the records load, or when no exercise has an earlier
/// workout to compare with.
class _RecordLines extends StatelessWidget {
  const _RecordLines({required this.records});

  final List<DayRecord>? records;

  @override
  Widget build(BuildContext context) {
    final records = this.records;
    if (records == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (records.isEmpty)
            Text(context.l10n.summaryNoRecords, style: muted),
          for (final record in records) _RecordLine(record: record),
        ],
      ),
    );
  }
}

class _RecordLine extends StatelessWidget {
  const _RecordLine({required this.record});

  final DayRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            Icons.emoji_events_outlined,
            size: 18,
            color: theme.colorScheme.tertiary,
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(_text(context.l10n))),
        ],
      ),
    );
  }

  String _text(AppLocalizations l10n) {
    final name = record.exerciseName;
    final value = formatWeight(record.valueKg);
    return switch (record.kind) {
      DayRecordKind.maxWeight => l10n.summaryRecordMaxWeight(name, value),
      DayRecordKind.oneRepMax => l10n.summaryRecordOneRepMax(name, value),
      DayRecordKind.volume => l10n.summaryRecordVolume(name, value),
    };
  }
}
