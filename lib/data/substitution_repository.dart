import 'dart:math';

import 'package:drift/drift.dart';

import 'database.dart';

/// The rows and sets of one session before a swap or a move.
/// [SubstitutionRepository.undo] puts them back.
class SessionSnapshot {
  const SessionSnapshot({
    required this.sessionId,
    required this.rows,
    required this.sets,
  });

  final int sessionId;
  final List<SessionExercise> rows;
  final List<SetLog> sets;

  /// The number of sets logged on the session row [rowId].
  int setCountOf(int rowId) =>
      sets.where((s) => s.sessionExerciseId == rowId).length;
}

/// The result of [SubstitutionRepository.replaceSessionExercise].
class Substitution {
  const Substitution({required this.sessionExerciseId, required this.before});

  /// The session row that now holds the substitute.
  final int sessionExerciseId;

  /// The session before the swap.
  final SessionSnapshot before;
}

/// Swaps a busy exercise for another one in one session only. The plan
/// never changes, so the next session starts with the planned exercise.
class SubstitutionRepository {
  SubstitutionRepository(this._db);

  final AppDatabase _db;

  $SessionExercisesTable get _rows => _db.sessionExercises;
  $SetLogsTable get _sets => _db.setLogs;

  /// Puts [exerciseId] in place of the exercise of [sessionExerciseId].
  ///
  /// Without logged sets the row changes in place: same id, position and
  /// targets, but no target weight, because weight does not carry over to
  /// other equipment. With logged sets the row keeps them and its target
  /// becomes the sets done, and a new row after it gets the remaining sets.
  /// The link to the planned exercise survives chained swaps, and a swap
  /// back to it clears the link.
  Future<Substitution> replaceSessionExercise({
    required int sessionExerciseId,
    required int exerciseId,
  }) {
    return _db.transaction(() async {
      final row = await _row(sessionExerciseId);
      final before = await _snapshot(row.sessionId);
      final done = before.setCountOf(row.id);
      final planned = row.replacesExerciseId ?? row.exerciseId;
      final substitute = row.copyWith(
        exerciseId: exerciseId,
        targetWeightKg: const Value(null),
        replacesExerciseId: Value(exerciseId == planned ? null : planned),
      );
      final id = done == 0
          ? await _replaceInPlace(substitute)
          : await _split(row, substitute, done);
      return Substitution(sessionExerciseId: id, before: before);
    });
  }

  Future<int> _replaceInPlace(SessionExercise substitute) async {
    await _db.update(_rows).replace(substitute);
    return substitute.id;
  }

  /// Closes [row] at [done] sets and inserts [substitute] right after it.
  Future<int> _split(
    SessionExercise row,
    SessionExercise substitute,
    int done,
  ) async {
    await _shiftAfter(row.sessionId, row.position);
    await _db.update(_rows).replace(row.copyWith(targetSets: Value(done)));
    final remaining = row.targetSets == null
        ? null
        : max(1, row.targetSets! - done);
    final companion = substitute
        .toCompanion(true)
        .copyWith(
          id: const Value.absent(),
          position: Value(row.position + 1),
          targetSets: Value(remaining),
        );
    return _db.into(_rows).insert(companion);
  }

  /// Moves every row after [position] one place down.
  Future<void> _shiftAfter(int sessionId, int position) {
    final query = _db.update(_rows)
      ..where(
        (r) =>
            r.sessionId.equals(sessionId) &
            r.position.isBiggerThanValue(position),
      );
    return query.write(
      SessionExercisesCompanion.custom(
        position: _rows.position + const Constant(1),
      ),
    );
  }

  /// Puts [sessionExerciseId] after the last exercise of its session.
  /// Returns the session before the move.
  Future<SessionSnapshot> moveSessionExerciseToEnd(int sessionExerciseId) {
    return _db.transaction(() async {
      final row = await _row(sessionExerciseId);
      final before = await _snapshot(row.sessionId);
      final last = before.rows.map((r) => r.position).reduce(max);
      await _db.update(_rows).replace(row.copyWith(position: last + 1));
      return before;
    });
  }

  /// The exercise that most recently stood in for [exerciseId] in a
  /// finished session, or null when it was never swapped.
  Future<int?> lastSubstituteFor(int exerciseId) {
    final sessions = _db.workoutSessions;
    final query =
        _db.selectOnly(_rows).join([
            innerJoin(
              sessions,
              sessions.id.equalsExp(_rows.sessionId),
              useColumns: false,
            ),
          ])
          ..addColumns([_rows.exerciseId])
          ..where(
            _rows.replacesExerciseId.equals(exerciseId) &
                sessions.finishedAt.isNotNull(),
          )
          ..orderBy([
            OrderingTerm.desc(sessions.startedAt),
            OrderingTerm.desc(_rows.id),
          ])
          ..limit(1);
    return query.map((r) => r.read(_rows.exerciseId)).getSingleOrNull();
  }

  /// The exercise ids of the session, so that no swap repeats one of them.
  Future<Set<int>> exerciseIdsInSession(int sessionId) async {
    final query = _db.selectOnly(_rows)
      ..addColumns([_rows.exerciseId])
      ..where(_rows.sessionId.equals(sessionId));
    final ids = await query.map((r) => r.read(_rows.exerciseId)!).get();
    return ids.toSet();
  }

  /// Puts the session back as it was in [snapshot]: the rows added after it
  /// go away with their sets, the sets logged after it go away, and every
  /// other row gets its old values.
  Future<void> undo(SessionSnapshot snapshot) {
    return _db.transaction(() async {
      final rowIds = [for (final row in snapshot.rows) row.id];
      await _deleteRowsNotIn(snapshot.sessionId, rowIds);
      await _deleteSetsNotIn(rowIds, {for (final set in snapshot.sets) set.id});
      for (final row in snapshot.rows) {
        await _db.update(_rows).replace(row);
      }
    });
  }

  Future<void> _deleteRowsNotIn(int sessionId, List<int> rowIds) {
    final query = _db.delete(_rows)
      ..where((r) => r.sessionId.equals(sessionId) & r.id.isNotIn(rowIds));
    return query.go();
  }

  Future<void> _deleteSetsNotIn(List<int> rowIds, Set<int> setIds) {
    final query = _db.delete(_sets)
      ..where((s) => s.sessionExerciseId.isIn(rowIds) & s.id.isNotIn(setIds));
    return query.go();
  }

  /// The exercise row of [id].
  Future<Exercise> exerciseById(int id) {
    final query = _db.select(_db.exercises)..where((e) => e.id.equals(id));
    return query.getSingle();
  }

  Future<SessionExercise> _row(int id) =>
      (_db.select(_rows)..where((r) => r.id.equals(id))).getSingle();

  Future<SessionSnapshot> _snapshot(int sessionId) async {
    final rows = await (_db.select(
      _rows,
    )..where((r) => r.sessionId.equals(sessionId))).get();
    final sets =
        await (_db.select(_sets)..where(
              (s) => s.sessionExerciseId.isIn([for (final r in rows) r.id]),
            ))
            .get();
    return SessionSnapshot(sessionId: sessionId, rows: rows, sets: sets);
  }
}
