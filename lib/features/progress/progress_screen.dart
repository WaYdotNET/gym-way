import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../exercises/exercise_thumbnail.dart';
import 'exercise_progress_screen.dart';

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
            children: [for (final item in items) _tile(context, item)],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, TrackedExercise item) {
    final last = item.lastSet;
    final date = DateFormat('EEE d MMM').format(item.lastDate);
    return ListTile(
      leading: ExerciseThumbnail(item.exercise),
      title: Text(item.exercise.name),
      subtitle: Text(
        context.l10n.progressLastSet(
          formatWeight(last.weightKg),
          '${last.reps ?? '—'}',
          date,
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExerciseProgressScreen(exercise: item.exercise),
        ),
      ),
    );
  }
}
