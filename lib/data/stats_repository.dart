import 'package:drift/drift.dart';

import '../domain/stats.dart';
import 'database.dart';

/// Read-only aggregates over the logged sets, for the Progressi screen.
class StatsRepository {
  StatsRepository(this._db);

  final AppDatabase _db;

  $ExercisesTable get _catalog => _db.exercises;
  $WorkoutSessionsTable get _sessions => _db.workoutSessions;
  $SessionExercisesTable get _exercises => _db.sessionExercises;
  $SetLogsTable get _sets => _db.setLogs;

  /// Sets per muscle group of the finished sessions that start in the week
  /// from [weekStart] to the next Monday 00:00 local time, most sets first.
  /// A session belongs to the week of its start, as in the history, so a
  /// workout after midnight on Sunday stays in one week.
  Stream<List<MuscleVolume>> watchWeeklyVolume(DateTime weekStart) {
    final setCount = _sets.id.count();
    final query =
        _db.select(_catalog).join([
            innerJoin(
              _exercises,
              _exercises.exerciseId.equalsExp(_catalog.id),
              useColumns: false,
            ),
            innerJoin(
              _sessions,
              _sessions.id.equalsExp(_exercises.sessionId),
              useColumns: false,
            ),
            innerJoin(
              _sets,
              _sets.sessionExerciseId.equalsExp(_exercises.id),
              useColumns: false,
            ),
          ])
          ..addColumns([setCount])
          ..where(_finishedInWeek(weekStart))
          ..groupBy([_catalog.id]);
    return query.watch().map(
      (rows) => tallyMuscleVolume([
        for (final row in rows) (row.readTable(_catalog), row.read(setCount)!),
      ]),
    );
  }

  Expression<bool> _finishedInWeek(DateTime weekStart) {
    final startedAt = _sessions.startedAt;
    return _sessions.finishedAt.isNotNull() &
        startedAt.isBiggerOrEqualValue(weekStart) &
        startedAt.isSmallerThanValue(nextWeekStart(weekStart));
  }
}
