import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../data/stats_repository.dart';
import '../../l10n/l10n.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/stats.dart';
import '../../shared/widgets/body_heat_map.dart';
import '../../shared/widgets/muscle_badge.dart';
import '../../theme/muscle_colors.dart';
import '../exercises/exercise_thumbnail.dart';
import '../exercises/labels.dart';
import 'exercise_progress_screen.dart';

/// The weekly volume map, then every exercise with at least one weighted
/// set, with its latest set.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.progressTitle)),
      body: StreamBuilder<List<TrackedExercise>>(
        stream: AppScope.of(context).sessions.watchTrackedExercises(),
        builder: (context, snapshot) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            const WeeklyVolumeCard(),
            ..._trackedSection(context, snapshot.data),
          ],
        ),
      ),
    );
  }

  List<Widget> _trackedSection(
    BuildContext context,
    List<TrackedExercise>? items,
  ) {
    if (items == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(context.l10n.progressEmpty, textAlign: TextAlign.center),
        ),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          context.l10n.progressTrackedExercises,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final item in items) _tile(context, item),
    ];
  }

  Widget _tile(BuildContext context, TrackedExercise item) {
    final last = item.lastSet;
    final date = DateFormat('d MMM yyyy').format(item.lastDate);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: ExerciseThumbnail(item.exercise, size: 56),
        title: Text(item.exercise.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.exercise.primaryMuscle != null) ...[
              const SizedBox(height: 4),
              MuscleBadge(muscle: item.exercise.primaryMuscle, compact: true),
            ],
            const SizedBox(height: 4),
            Text(
              context.l10n.progressLastSet(
                formatWeight(last.weightKg),
                '${last.reps ?? '—'}',
                date,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ExerciseProgressScreen(exercise: item.exercise),
          ),
        ),
      ),
    );
  }
}

/// Sets per muscle group of one week on the body map, with a legend that
/// gives the same numbers in words. The arrows move one week back or
/// forward, never past the current week.
class WeeklyVolumeCard extends StatefulWidget {
  const WeeklyVolumeCard({super.key});

  @override
  State<WeeklyVolumeCard> createState() => _WeeklyVolumeCardState();
}

class _WeeklyVolumeCardState extends State<WeeklyVolumeCard> {
  final DateTime _currentWeek = weekStartOf(DateTime.now());
  late DateTime _week = _currentWeek;
  late StatsRepository _stats;
  late Stream<List<MuscleVolume>> _volumes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stats = StatsRepository(AppScope.of(context).db);
    _volumes = _stats.watchWeeklyVolume(_week);
  }

  void _showWeek(DateTime week) {
    setState(() {
      _week = week;
      _volumes = _stats.watchWeeklyVolume(week);
    });
  }

  bool get _isCurrentWeek => !_week.isBefore(_currentWeek);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                context.l10n.progressWeekHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<MuscleVolume>>(
              stream: _volumes,
              builder: (context, snapshot) => _body(context, snapshot.data),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.progressWeekTitle, style: theme.textTheme.titleMedium),
              Text(_weekLabel(l10n), style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
        IconButton(
          tooltip: l10n.progressWeekPrevious,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _showWeek(previousWeekStart(_week)),
        ),
        IconButton(
          tooltip: l10n.progressWeekNext,
          icon: const Icon(Icons.chevron_right),
          onPressed: _isCurrentWeek
              ? null
              : () => _showWeek(nextWeekStart(_week)),
        ),
      ],
    );
  }

  /// `Questa settimana`, or Monday to Sunday of a past week.
  String _weekLabel(AppLocalizations l10n) {
    if (_isCurrentWeek) return l10n.progressWeekCurrent;
    final sunday = nextWeekStart(_week).subtract(const Duration(hours: 12));
    return l10n.progressWeekRange(
      DateFormat('d MMM').format(_week),
      DateFormat('d MMM yyyy').format(sunday),
    );
  }

  Widget _body(BuildContext context, List<MuscleVolume>? volumes) {
    if (volumes == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (volumes.isEmpty) return _emptyWeek(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<BodyFigure>(
          valueListenable: AppScope.of(context).settings.bodyFigure,
          builder: (context, figure, _) =>
              BodyHeatMap(figure: figure, volumes: volumes),
        ),
        const SizedBox(height: 12),
        for (final volume in volumes) _WeeklyVolumeRow(volume: volume),
      ],
    );
  }

  Widget _emptyWeek(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        context.l10n.progressWeekEmpty,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One legend row: color dot, muscle name and sets, read out as one phrase.
class _WeeklyVolumeRow extends StatelessWidget {
  const _WeeklyVolumeRow({required this.volume});

  final MuscleVolume volume;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = muscleLabel(context.l10n, volume.muscle);
    final sets = formatNumber(volume.sets);
    return Semantics(
      label: context.l10n.progressWeekMuscleSets(label, sets),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: MuscleColors.getMuscleColor(volume.muscle),
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(dimension: 12),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(sets, style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}
