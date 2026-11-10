import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../shared/widgets/muscle_badge.dart';
import '../exercises/exercise_thumbnail.dart';
import 'exercise_progress_screen.dart';

/// Every exercise with at least one weighted set, with its latest set.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.progressTitle)),
      body: StreamBuilder<List<TrackedExercise>>(
        stream: AppScope.of(context).sessions.watchTrackedExercises(),
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(child: Text(context.l10n.progressEmpty));
          }
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [for (final item in items) _tile(context, item)],
          );
        },
      ),
    );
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
