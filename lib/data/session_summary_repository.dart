import 'package:drift/drift.dart';

import '../domain/models.dart';
import '../domain/session_summary.dart';
import 'database.dart';

typedef _EarlierSets = Map<int, Map<int, (DateTime, List<SetLog>)>>;

const _noSessions = <(DateTime, List<SetLog>)>[];

/// Read-only queries for the summary of one finished workout.
class SessionSummaryRepository {
  SessionSummaryRepository(this._db);

  final AppDatabase _db;

  $WorkoutSessionsTable get _sessions => _db.workoutSessions;
  $SessionExercisesTable get _exercises => _db.sessionExercises;
  $SetLogsTable get _sets => _db.setLogs;

  /// Each exercise of [exercises] with its sets in [session], and its sets
  /// in every finished session that started before [session], oldest
  /// first. An exercise that is twice in [session] is one comparison.
  Future<List<ExerciseComparison>> comparisonsFor(
    WorkoutSession session,
    List<SessionExerciseWithSets> exercises,
  ) async {
    final today = _setsByExercise(exercises);
    final earlier = await _earlierSets(session, today.keys);
    return [
      for (final MapEntry(key: id, value: (exercise, sets)) in today.entries)
        ExerciseComparison(
          exercise: exercise,
          today: progressPointOf(session.startedAt, sets),
          earlier: [
            for (final (date, sets) in earlier[id]?.values ?? _noSessions)
              progressPointOf(date, sets),
          ],
        ),
    ];
  }

  /// The sets of [exercises] by exercise id, in session order.
  Map<int, (Exercise, List<SetLog>)> _setsByExercise(
    List<SessionExerciseWithSets> exercises,
  ) {
    final grouped = <int, (Exercise, List<SetLog>)>{};
    for (final item in exercises) {
      final entry = grouped.putIfAbsent(item.exercise.id, () {
        return (item.exercise, <SetLog>[]);
      });
      entry.$2.addAll(item.sets);
    }
    return grouped;
  }

  /// The sets of [exerciseIds] in the finished sessions that started before
  /// [session], by exercise id and then by session id, oldest first.
  Future<_EarlierSets> _earlierSets(
    WorkoutSession session,
    Iterable<int> exerciseIds,
  ) async {
    final isEarlier =
        _sessions.finishedAt.isNotNull() &
        _sessions.startedAt.isSmallerThanValue(session.startedAt);
    final query =
        _db.select(_sets).join([
            innerJoin(
              _exercises,
              _exercises.id.equalsExp(_sets.sessionExerciseId),
            ),
            innerJoin(_sessions, _sessions.id.equalsExp(_exercises.sessionId)),
          ])
          ..where(isEarlier & _exercises.exerciseId.isIn(exerciseIds))
          ..orderBy([
            OrderingTerm.asc(_sessions.startedAt),
            OrderingTerm.asc(_sessions.id),
            OrderingTerm.asc(_exercises.position),
            OrderingTerm.asc(_sets.setNumber),
          ]);
    return _groupByExerciseAndSession(await query.get());
  }

  _EarlierSets _groupByExerciseAndSession(List<TypedResult> rows) {
    final grouped = <int, Map<int, (DateTime, List<SetLog>)>>{};
    for (final row in rows) {
      final session = row.readTable(_sessions);
      final exerciseId = row.readTable(_exercises).exerciseId;
      grouped
          .putIfAbsent(exerciseId, () => {})
          .putIfAbsent(session.id, () => (session.startedAt, []))
          .$2
          .add(row.readTable(_sets));
    }
    return grouped;
  }
}
