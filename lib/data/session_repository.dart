import 'package:drift/drift.dart';

import '../domain/models.dart';
import '../domain/weight_trend.dart';
import 'database.dart';
import 'plan_repository.dart';

class SessionRepository {
  SessionRepository(this._db, {DateTime Function() now = DateTime.now})
    : _now = now,
      _plans = PlanRepository(_db, now: now);

  final AppDatabase _db;
  final DateTime Function() _now;
  final PlanRepository _plans;

  $WorkoutSessionsTable get _sessions => _db.workoutSessions;
  $SessionExercisesTable get _exercises => _db.sessionExercises;
  $SetLogsTable get _sets => _db.setLogs;

  Stream<WorkoutSession?> watchOpenSession() {
    final query = _db.select(_sessions)
      ..where((s) => s.finishedAt.isNull())
      ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
      ..limit(1);
    return query.watchSingleOrNull();
  }

  /// Emits null once the session is deleted.
  Stream<WorkoutSession?> watchSession(int id) =>
      _sessionById(id).watchSingleOrNull();

  Future<WorkoutSession> getSession(int id) => _sessionById(id).getSingle();

  SimpleSelectStatement<$WorkoutSessionsTable, WorkoutSession> _sessionById(
    int id,
  ) => _db.select(_sessions)..where((s) => s.id.equals(id));

  /// Starts a session and snapshots the day's targets into it.
  Future<int> startSession(int planDayId) {
    return _db.transaction(() async {
      final day = await (_db.select(
        _db.planDays,
      )..where((d) => d.id.equals(planDayId))).getSingle();
      final plan = await _plans.getPlan(day.planId);
      final sessionId = await _db
          .into(_sessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              planDayId: Value(planDayId),
              planName: plan.name,
              dayLabel: _dayLabel(day),
              startedAt: _now(),
            ),
          );
      await _copyDayExercises(planDayId, sessionId);
      return sessionId;
    });
  }

  String _dayLabel(PlanDay day) =>
      day.focus.isEmpty ? day.name : '${day.name} (${day.focus})';

  Future<void> _copyDayExercises(int planDayId, int sessionId) async {
    final query = _db.select(_db.planExercises)
      ..where((e) => e.dayId.equals(planDayId));
    final planExercises = await query.get();
    await _db.batch((batch) {
      batch.insertAll(_exercises, [
        for (final e in planExercises)
          SessionExercisesCompanion.insert(
            sessionId: sessionId,
            exerciseId: e.exerciseId,
            position: e.position,
            targetSets: Value(e.targetSets),
            targetReps: Value(e.targetReps),
            targetDurationSeconds: Value(e.targetDurationSeconds),
            restSeconds: Value(e.restSeconds),
            targetWeightKg: Value(e.targetWeightKg),
            notes: Value(e.notes),
          ),
      ]);
    });
  }

  /// Closes the session now. Returns false when the session had no sets:
  /// then it is deleted, because an empty workout is noise in the history.
  Future<bool> finishSession(int id) => _closeSession(id, (_) => _now());

  /// Closes an abandoned session at the time of its last set. Returns false
  /// when the session had no sets: then it is deleted.
  Future<bool> finishSessionAtLastSet(int id) =>
      _closeSession(id, (lastSet) => lastSet);

  Future<bool> _closeSession(
    int id,
    DateTime Function(DateTime lastSet) finishedAt,
  ) {
    return _db.transaction(() async {
      final lastSet = await _lastSetTime(id);
      if (lastSet == null) {
        await deleteSession(id);
        return false;
      }
      await _setFinishedAt(id, finishedAt(lastSet));
      return true;
    });
  }

  Future<DateTime?> _lastSetTime(int sessionId) {
    final lastCompletedAt = _sets.completedAt.max();
    final query =
        _db.selectOnly(_sets).join([
            innerJoin(
              _exercises,
              _exercises.id.equalsExp(_sets.sessionExerciseId),
              useColumns: false,
            ),
          ])
          ..addColumns([lastCompletedAt])
          ..where(_exercises.sessionId.equals(sessionId));
    return query.map((r) => r.read(lastCompletedAt)).getSingle();
  }

  Future<void> _setFinishedAt(int id, DateTime finishedAt) {
    return (_db.update(_sessions)..where((s) => s.id.equals(id))).write(
      WorkoutSessionsCompanion(finishedAt: Value(finishedAt)),
    );
  }

  /// Closes, at their last set, the open sessions with no activity (last
  /// set, or start when there are no sets) for longer than [after]. Open
  /// sessions without sets are deleted. Returns the ids closed or deleted.
  Future<List<int>> closeStaleSessions({
    Duration after = const Duration(hours: 3),
  }) async {
    final open = await (_db.select(
      _sessions,
    )..where((s) => s.finishedAt.isNull())).get();
    final closed = <int>[];
    for (final session in open) {
      final lastActivity = await _lastSetTime(session.id) ?? session.startedAt;
      if (_now().difference(lastActivity) <= after) continue;
      await finishSessionAtLastSet(session.id);
      closed.add(session.id);
    }
    return closed;
  }

  Future<void> deleteSession(int id) =>
      (_db.delete(_sessions)..where((s) => s.id.equals(id))).go();

  /// Appends an exercise without targets to the session.
  Future<int> addExerciseToSession(int sessionId, int exerciseId) {
    return _db.transaction(() async {
      final maxPosition = _exercises.position.max();
      final query = _db.selectOnly(_exercises)
        ..addColumns([maxPosition])
        ..where(_exercises.sessionId.equals(sessionId));
      final current = await query.map((r) => r.read(maxPosition)).getSingle();
      return _db
          .into(_exercises)
          .insert(
            SessionExercisesCompanion.insert(
              sessionId: sessionId,
              exerciseId: exerciseId,
              position: (current ?? 0) + 1,
            ),
          );
    });
  }

  Stream<List<SessionExerciseWithSets>> watchSessionExercises(int sessionId) {
    final query =
        _db.select(_exercises).join([
            innerJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_exercises.exerciseId),
            ),
            leftOuterJoin(
              _sets,
              _sets.sessionExerciseId.equalsExp(_exercises.id),
            ),
          ])
          ..where(_exercises.sessionId.equals(sessionId))
          ..orderBy([
            OrderingTerm.asc(_exercises.position),
            OrderingTerm.asc(_exercises.id),
            OrderingTerm.asc(_sets.setNumber),
          ]);
    return query.watch().map(_groupSetsByExercise);
  }

  List<SessionExerciseWithSets> _groupSetsByExercise(List<TypedResult> rows) {
    final grouped = <int, SessionExerciseWithSets>{};
    for (final row in rows) {
      final target = row.readTable(_exercises);
      final entry = grouped.putIfAbsent(
        target.id,
        () => SessionExerciseWithSets(
          target: target,
          exercise: row.readTable(_db.exercises),
          sets: [],
        ),
      );
      final set = row.readTableOrNull(_sets);
      if (set != null) entry.sets.add(set);
    }
    return grouped.values.toList();
  }

  Future<int> logSet({
    required int sessionExerciseId,
    int? reps,
    double? weightKg,
    int? durationSeconds,
  }) {
    return _db.transaction(() async {
      final count = _sets.id.count();
      final query = _db.selectOnly(_sets)
        ..addColumns([count])
        ..where(_sets.sessionExerciseId.equals(sessionExerciseId));
      final logged = await query.map((r) => r.read(count)).getSingle();
      return _db
          .into(_sets)
          .insert(
            SetLogsCompanion.insert(
              sessionExerciseId: sessionExerciseId,
              setNumber: (logged ?? 0) + 1,
              reps: Value(reps),
              weightKg: Value(weightKg),
              durationSeconds: Value(durationSeconds),
              completedAt: _now(),
            ),
          );
    });
  }

  Future<void> updateSet(SetLog set) => _db.update(_sets).replace(set);

  /// One logged set, as stored now.
  Future<SetLog> getSet(int id) =>
      (_db.select(_sets)..where((s) => s.id.equals(id))).getSingle();

  /// Changes the rest of one exercise of a session. The plan keeps its rest.
  Future<void> updateRestSeconds(int sessionExerciseId, int? restSeconds) {
    final query = _db.update(_exercises)
      ..where((e) => e.id.equals(sessionExerciseId));
    return query.write(
      SessionExercisesCompanion(restSeconds: Value(restSeconds)),
    );
  }

  /// Deletes a set, then renumbers the remaining sets 1..n by time.
  Future<void> deleteSet(int id) {
    return _db.transaction(() async {
      final set = await (_db.select(
        _sets,
      )..where((s) => s.id.equals(id))).getSingle();
      await (_db.delete(_sets)..where((s) => s.id.equals(id))).go();
      await _renumberSets(set.sessionExerciseId);
    });
  }

  Future<void> _renumberSets(int sessionExerciseId) async {
    final query = _db.select(_sets)
      ..where((s) => s.sessionExerciseId.equals(sessionExerciseId))
      ..orderBy([
        (s) => OrderingTerm.asc(s.completedAt),
        (s) => OrderingTerm.asc(s.id),
      ]);
    final remaining = await query.get();
    for (final (index, set) in remaining.indexed) {
      await updateSet(set.copyWith(setNumber: index + 1));
    }
  }

  /// Suggests weight and reps for the next work set with the reverse
  /// pyramid. The first set follows the top set of the most recent other
  /// finished session, one [weightStep] up when it reached the target reps,
  /// and falls back to the plan targets without history. A following set
  /// keeps the weight of the previous set of this session, one
  /// [weightStep] down when that set missed the target reps.
  Future<SetSuggestion> suggestionFor({
    required SessionExercise target,
    required int currentSessionId,
    required double weightStep,
  }) async {
    final previous = await _latestSessionSet(target);
    if (previous != null) {
      return _followingSetSuggestion(target, previous, weightStep);
    }
    final last = await lastPerformance(
      exerciseId: target.exerciseId,
      currentSessionId: currentSessionId,
    );
    final history = last?.sets ?? const <SetLog>[];
    return _firstSetSuggestion(target, history, weightStep);
  }

  /// The first set from the top set of [history], the sets of the last
  /// session, or from the plan targets when [history] is empty.
  SetSuggestion _firstSetSuggestion(
    SessionExercise target,
    List<SetLog> history,
    double weightStep,
  ) {
    final top = topSetOf(history) ?? history.firstOrNull;
    if (top == null) {
      return SetSuggestion(
        weightKg: target.targetWeightKg,
        reps: target.targetReps,
      );
    }
    final nextKg = progressionWeight(target, history, weightStep: weightStep);
    return SetSuggestion(
      weightKg: nextKg ?? top.weightKg,
      reps: target.targetReps ?? top.reps,
    );
  }

  /// The set after [previous]: its weight, one [weightStep] lower when it
  /// missed the target reps, with the target reps or else its reps.
  SetSuggestion _followingSetSuggestion(
    SessionExercise target,
    SetLog previous,
    double weightStep,
  ) {
    final targetReps = target.targetReps;
    final missed = targetReps != null && (previous.reps ?? 0) < targetReps;
    final weight = previous.weightKg;
    return SetSuggestion(
      weightKg: missed ? _oneStepDown(weight, weightStep) : weight,
      reps: targetReps ?? previous.reps,
    );
  }

  /// [weightKg] minus [weightStep], or [weightKg] when the result is not
  /// above zero.
  static double? _oneStepDown(double? weightKg, double weightStep) {
    if (weightKg == null) return null;
    final lower = weightKg - weightStep;
    return lower > 0 ? lower : weightKg;
  }

  /// The set of [target] with the highest set number in its session.
  Future<SetLog?> _latestSessionSet(SessionExercise target) {
    final query = _db.select(_sets)
      ..where((s) => s.sessionExerciseId.equals(target.id))
      ..orderBy([(s) => OrderingTerm.desc(s.setNumber)])
      ..limit(1);
    return query.getSingleOrNull();
  }

  /// The sets of [exerciseId] in the most recent finished session other
  /// than [currentSessionId], or null when no such session has sets.
  Future<LastPerformance?> lastPerformance({
    required int exerciseId,
    required int currentSessionId,
  }) async {
    final query = _workSetsQuery()
      ..where(
        _exercises.exerciseId.equals(exerciseId) &
            _sessions.id.equals(currentSessionId).not(),
      )
      ..orderBy([
        OrderingTerm.desc(_sessions.startedAt),
        OrderingTerm.desc(_sessions.id),
        OrderingTerm.asc(_exercises.position),
        OrderingTerm.asc(_sets.setNumber),
      ]);
    final latest = _groupBySession(await query.get()).firstOrNull;
    if (latest == null) return null;
    final (session, sets) = latest;
    return LastPerformance(date: session.startedAt, sets: sets);
  }

  /// The weight trend of [target] over [exerciseSessions]. Null when no
  /// such session has a set with a weight.
  Future<WeightTrend?> weightTrend({
    required SessionExercise target,
    required double weightStep,
  }) async {
    final history = await exerciseSessions(target);
    return weightTrendOf(history, target: target, weightStep: weightStep);
  }

  /// The sets of the exercise of [target] in each finished session, oldest
  /// first, without the session of [target].
  Future<List<ExerciseSession>> exerciseSessions(SessionExercise target) async {
    final query = _workSetsQuery()
      ..where(
        _exercises.exerciseId.equals(target.exerciseId) &
            _sessions.id.equals(target.sessionId).not(),
      )
      ..orderBy([
        OrderingTerm.asc(_sessions.startedAt),
        OrderingTerm.asc(_sessions.id),
        OrderingTerm.asc(_exercises.position),
        OrderingTerm.asc(_sets.setNumber),
      ]);
    return [
      for (final (session, sets) in _groupBySession(await query.get()))
        (date: session.startedAt, sets: sets),
    ];
  }

  /// Sets of finished sessions, joined with their exercise and session.
  JoinedSelectStatement<HasResultSet, dynamic> _workSetsQuery() {
    return _db.select(_sets).join([
      innerJoin(_exercises, _exercises.id.equalsExp(_sets.sessionExerciseId)),
      innerJoin(_sessions, _sessions.id.equalsExp(_exercises.sessionId)),
    ])..where(_sessions.finishedAt.isNotNull());
  }

  /// Finished sessions with at least one set, newest first.
  Stream<List<SessionSummary>> watchFinishedSessions() {
    final workSetCount = _sets.id.count();
    final volume = (_sets.weightKg * _sets.reps.cast<double>()).sum();
    final query =
        _db.select(_sessions).join([
            innerJoin(
              _exercises,
              _exercises.sessionId.equalsExp(_sessions.id),
              useColumns: false,
            ),
            innerJoin(
              _sets,
              _sets.sessionExerciseId.equalsExp(_exercises.id),
              useColumns: false,
            ),
          ])
          ..addColumns([workSetCount, volume])
          ..where(_sessions.finishedAt.isNotNull())
          ..groupBy([_sessions.id])
          ..orderBy([OrderingTerm.desc(_sessions.startedAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          SessionSummary(
            session: row.readTable(_sessions),
            workSetCount: row.read(workSetCount) ?? 0,
            volumeKg: row.read(volume) ?? 0,
          ),
      ],
    );
  }

  /// For each day of [planId], the start of its latest finished session
  /// with at least one set, keyed by plan day id.
  Stream<Map<int, DateTime>> watchLastDayDates(int planId) {
    final lastStart = _sessions.startedAt.max();
    final query =
        _db.selectOnly(_sessions).join([
            innerJoin(
              _db.planDays,
              _db.planDays.id.equalsExp(_sessions.planDayId),
              useColumns: false,
            ),
            innerJoin(
              _exercises,
              _exercises.sessionId.equalsExp(_sessions.id),
              useColumns: false,
            ),
            innerJoin(
              _sets,
              _sets.sessionExerciseId.equalsExp(_exercises.id),
              useColumns: false,
            ),
          ])
          ..addColumns([_sessions.planDayId, lastStart])
          ..where(
            _db.planDays.planId.equals(planId) &
                _sessions.finishedAt.isNotNull(),
          )
          ..groupBy([_sessions.planDayId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.read(_sessions.planDayId)!: row.read(lastStart)!,
      },
    );
  }

  /// Moves the session to the calendar day of [newDate], keeping its time of
  /// day and the gaps between sets.
  Future<void> shiftSessionDate(int id, DateTime newDate) {
    return _db.transaction(() async {
      final session = await getSession(id);
      final start = session.startedAt;
      final target = DateTime(
        newDate.year,
        newDate.month,
        newDate.day,
        start.hour,
        start.minute,
        start.second,
      );
      final delta = target.difference(start);
      await _db
          .update(_sessions)
          .replace(
            session.copyWith(
              startedAt: target,
              finishedAt: Value(session.finishedAt?.add(delta)),
            ),
          );
      await _shiftSets(id, delta);
    });
  }

  Future<void> _shiftSets(int sessionId, Duration delta) {
    final sessionExerciseIds = _db.selectOnly(_exercises)
      ..addColumns([_exercises.id])
      ..where(_exercises.sessionId.equals(sessionId));
    final query = _db.update(_sets)
      ..where((s) => s.sessionExerciseId.isInQuery(sessionExerciseIds));
    return query.write(
      SetLogsCompanion.custom(completedAt: _sets.completedAt + delta),
    );
  }

  /// Exercises with at least one weighted work set in a finished session,
  /// with their latest such set, sorted by name.
  Stream<List<TrackedExercise>> watchTrackedExercises() {
    final query = _workSetsQuery()
      ..join([
        innerJoin(
          _db.exercises,
          _db.exercises.id.equalsExp(_exercises.exerciseId),
        ),
      ])
      ..where(_sets.weightKg.isNotNull())
      ..orderBy([
        OrderingTerm.desc(_sets.completedAt),
        OrderingTerm.desc(_sets.id),
      ]);
    return query.watch().map(_latestPerExercise);
  }

  List<TrackedExercise> _latestPerExercise(List<TypedResult> rows) {
    final latest = <int, TrackedExercise>{};
    for (final row in rows) {
      final exercise = row.readTable(_db.exercises);
      latest.putIfAbsent(
        exercise.id,
        () => TrackedExercise(
          exercise: exercise,
          lastSet: row.readTable(_sets),
          lastDate: row.readTable(_sessions).startedAt,
        ),
      );
    }
    final tracked = latest.values.toList();
    tracked.sort(
      (a, b) => a.exercise.name.toLowerCase().compareTo(
        b.exercise.name.toLowerCase(),
      ),
    );
    return tracked;
  }

  /// One point per finished session, oldest first, from weighted work sets.
  Future<List<ProgressPoint>> progressFor(int exerciseId) async {
    final query = _workSetsQuery()
      ..where(
        _exercises.exerciseId.equals(exerciseId) & _sets.weightKg.isNotNull(),
      )
      ..orderBy([
        OrderingTerm.asc(_sessions.startedAt),
        OrderingTerm.asc(_sessions.id),
        OrderingTerm.asc(_exercises.position),
        OrderingTerm.asc(_sets.setNumber),
      ]);
    final rows = await query.get();
    return _groupBySession(rows).map(_progressPoint).toList();
  }

  List<(WorkoutSession, List<SetLog>)> _groupBySession(List<TypedResult> rows) {
    final grouped = <int, (WorkoutSession, List<SetLog>)>{};
    for (final row in rows) {
      final session = row.readTable(_sessions);
      grouped
          .putIfAbsent(session.id, () => (session, []))
          .$2
          .add(row.readTable(_sets));
    }
    return grouped.values.toList();
  }

  ProgressPoint _progressPoint((WorkoutSession, List<SetLog>) entry) {
    final (session, sets) = entry;
    var maxWeight = 0.0;
    var volume = 0.0;
    for (final set in sets) {
      final weight = set.weightKg!;
      if (weight > maxWeight) maxWeight = weight;
      volume += weight * (set.reps ?? 0);
    }
    return ProgressPoint(
      date: session.startedAt,
      maxWeightKg: maxWeight,
      volumeKg: volume,
      workSets: sets,
    );
  }
}
