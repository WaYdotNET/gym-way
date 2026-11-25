import 'package:drift/drift.dart';

import '../domain/models.dart';
import 'database.dart';

/// What [PlanRepository.renameExercise] did.
enum RenameResult {
  done,

  /// Another exercise already has that name, so nothing changed.
  nameTaken,
}

class PlanRepository {
  PlanRepository(this._db, {this._now = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Returns the exercise named [name], creating it with [muscle] when
  /// missing. An existing exercise is returned unchanged.
  ///
  /// The name column is `COLLATE NOCASE`, so `chest press` matches
  /// `Chest press`.
  Future<Exercise> createExercise({
    required String name,
    String? muscle,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    final query = _db.select(_db.exercises)
      ..where((e) => e.name.equals(trimmed));
    final existing = await query.getSingleOrNull();
    if (existing != null) return existing;
    return _db
        .into(_db.exercises)
        .insertReturning(
          ExercisesCompanion.insert(
            name: trimmed,
            primaryMuscle: Value(muscle),
          ),
        );
  }

  /// Exercises whose name contains [query] (case-insensitive), limited to
  /// [muscle] when given, sorted by name.
  Stream<List<Exercise>> watchExercises({String query = '', String? muscle}) {
    final pattern = '%${_escapeLike(query.trim())}%';
    final select = _db.select(_db.exercises)
      ..where((e) => e.name.like(pattern, escapeChar: r'\'))
      ..orderBy([(e) => OrderingTerm.asc(e.name)]);
    if (muscle != null) select.where((e) => e.primaryMuscle.equals(muscle));
    return select.watch();
  }

  /// Escapes the LIKE wildcards, so `%` and `_` typed by the user match
  /// literally.
  String _escapeLike(String text) =>
      text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

  /// Distinct muscle keys of all exercises, sorted.
  Stream<List<String>> watchMuscles() {
    final muscle = _db.exercises.primaryMuscle;
    final query = _db.selectOnly(_db.exercises, distinct: true)
      ..addColumns([muscle])
      ..where(muscle.isNotNull())
      ..orderBy([OrderingTerm.asc(muscle)]);
    return query.map((row) => row.read(muscle)!).watch();
  }

  Future<void> setExerciseMuscle(int exerciseId, String? muscle) {
    return _updateExercise(
      exerciseId,
      ExercisesCompanion(primaryMuscle: Value(muscle)),
    );
  }

  /// Stores the file name of the user photo, or clears it with null.
  Future<void> setExercisePhoto(int exerciseId, String? photoFile) {
    return _updateExercise(
      exerciseId,
      ExercisesCompanion(photoFile: Value(photoFile)),
    );
  }

  /// Stores the trimmed [description]. An empty text stays empty, so the
  /// catalog text does not come back on the next launch.
  Future<void> setExerciseDescription(int exerciseId, String description) {
    return _updateExercise(
      exerciseId,
      ExercisesCompanion(description: Value(description.trim())),
    );
  }

  /// Renames the exercise to the trimmed [name].
  ///
  /// The name column is `UNIQUE COLLATE NOCASE`, so a name another exercise
  /// already has gives [RenameResult.nameTaken] instead of a database error.
  /// Only the case can change for the exercise itself.
  Future<RenameResult> renameExercise(int exerciseId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    return _db.transaction(() async {
      if (await _isNameTaken(trimmed, exerciseId)) {
        return RenameResult.nameTaken;
      }
      await _updateExercise(
        exerciseId,
        ExercisesCompanion(name: Value(trimmed)),
      );
      return RenameResult.done;
    });
  }

  /// True when an exercise other than [exerciseId] has [name].
  Future<bool> _isNameTaken(String name, int exerciseId) async {
    final query = _db.select(_db.exercises)
      ..where((e) => e.name.equals(name) & e.id.equals(exerciseId).not());
    return await query.getSingleOrNull() != null;
  }

  Future<void> _updateExercise(int id, ExercisesCompanion values) =>
      (_db.update(_db.exercises)..where((e) => e.id.equals(id))).write(values);

  Stream<List<Plan>> watchPlans() {
    final query = _db.select(_db.plans)
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]);
    return query.watch();
  }

  Stream<Plan?> watchActivePlan() {
    final query = _db.select(_db.plans)
      ..where((p) => p.isActive.equals(true))
      ..limit(1);
    return query.watchSingleOrNull();
  }

  /// Emits null once the plan is deleted.
  Stream<Plan?> watchPlan(int id) => _planById(id).watchSingleOrNull();

  Future<Plan> getPlan(int id) => _planById(id).getSingle();

  SimpleSelectStatement<$PlansTable, Plan> _planById(int id) =>
      _db.select(_db.plans)..where((p) => p.id.equals(id));

  Future<int> createPlan(String name) {
    return _db
        .into(_db.plans)
        .insert(PlansCompanion.insert(name: name, createdAt: _now()));
  }

  Future<void> updatePlan(Plan plan) => _db.update(_db.plans).replace(plan);

  Future<void> deletePlan(int id) =>
      (_db.delete(_db.plans)..where((p) => p.id.equals(id))).go();

  Future<void> setActivePlan(int id) {
    return _db.transaction(() async {
      await _db
          .update(_db.plans)
          .write(const PlansCompanion(isActive: Value(false)));
      await (_db.update(_db.plans)..where((p) => p.id.equals(id))).write(
        const PlansCompanion(isActive: Value(true)),
      );
    });
  }

  Stream<List<PlanDay>> watchDays(int planId) {
    final query = _db.select(_db.planDays)
      ..where((d) => d.planId.equals(planId))
      ..orderBy([(d) => OrderingTerm.asc(d.position)]);
    return query.watch();
  }

  /// Emits null once the day is deleted.
  Stream<PlanDay?> watchDay(int id) {
    final query = _db.select(_db.planDays)..where((d) => d.id.equals(id));
    return query.watchSingleOrNull();
  }

  Future<int> addDay(
    int planId, {
    required String name,
    required String focus,
  }) async {
    final maxPosition = _db.planDays.position.max();
    final query = _db.selectOnly(_db.planDays)
      ..addColumns([maxPosition])
      ..where(_db.planDays.planId.equals(planId));
    final current = await query.map((row) => row.read(maxPosition)).getSingle();
    return _db
        .into(_db.planDays)
        .insert(
          PlanDaysCompanion.insert(
            planId: planId,
            position: (current ?? 0) + 1,
            name: name,
            focus: Value(focus),
          ),
        );
  }

  Future<void> updateDay(PlanDay day) => _db.update(_db.planDays).replace(day);

  Future<void> deleteDay(int id) =>
      (_db.delete(_db.planDays)..where((d) => d.id.equals(id))).go();

  Stream<List<PlanExerciseWithName>> watchDayExercises(int dayId) {
    final query =
        _db.select(_db.planExercises).join([
            innerJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_db.planExercises.exerciseId),
            ),
          ])
          ..where(_db.planExercises.dayId.equals(dayId))
          ..orderBy([OrderingTerm.asc(_db.planExercises.position)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PlanExerciseWithName(
            target: row.readTable(_db.planExercises),
            exercise: row.readTable(_db.exercises),
          ),
      ],
    );
  }

  /// Inserts a new exercise at the end of the day when [id] is null,
  /// otherwise updates the existing row in place.
  Future<void> savePlanExercise({
    required int dayId,
    int? id,
    required int exerciseId,
    required ExerciseTarget target,
  }) {
    final values = _targetValues(exerciseId, target);
    return _db.transaction(() async {
      if (id == null) {
        await _insertPlanExercise(dayId, values);
        return;
      }
      await (_db.update(
        _db.planExercises,
      )..where((e) => e.id.equals(id))).write(values);
    });
  }

  PlanExercisesCompanion _targetValues(int exerciseId, ExerciseTarget target) {
    return PlanExercisesCompanion(
      exerciseId: Value(exerciseId),
      targetSets: Value(target.sets),
      targetReps: Value(target.reps),
      targetDurationSeconds: Value(target.durationSeconds),
      restSeconds: Value(target.restSeconds),
      targetWeightKg: Value(target.weightKg),
      notes: Value(target.notes),
    );
  }

  Future<void> _insertPlanExercise(
    int dayId,
    PlanExercisesCompanion values,
  ) async {
    final maxPosition = _db.planExercises.position.max();
    final query = _db.selectOnly(_db.planExercises)
      ..addColumns([maxPosition])
      ..where(_db.planExercises.dayId.equals(dayId));
    final current = await query.map((row) => row.read(maxPosition)).getSingle();
    await _db
        .into(_db.planExercises)
        .insert(
          values.copyWith(
            dayId: Value(dayId),
            position: Value((current ?? 0) + 1),
          ),
        );
  }

  Future<void> deletePlanExercise(int id) =>
      (_db.delete(_db.planExercises)..where((e) => e.id.equals(id))).go();

  /// Stores positions 1..n following [orderedIds].
  Future<void> reorderDayExercises(int dayId, List<int> orderedIds) {
    return _storePositions(orderedIds, (id, position) {
      final query = _db.update(_db.planExercises)
        ..where((e) => e.id.equals(id) & e.dayId.equals(dayId));
      return query.write(PlanExercisesCompanion(position: Value(position)));
    });
  }

  /// Stores day positions 1..n following [orderedIds]. Day names stay as
  /// they are: the user chose them.
  Future<void> reorderDays(int planId, List<int> orderedIds) {
    return _storePositions(orderedIds, (id, position) {
      final query = _db.update(_db.planDays)
        ..where((d) => d.id.equals(id) & d.planId.equals(planId));
      return query.write(PlanDaysCompanion(position: Value(position)));
    });
  }

  Future<void> _storePositions(
    List<int> orderedIds,
    Future<int> Function(int id, int position) write,
  ) {
    return _db.transaction(() async {
      for (final (index, id) in orderedIds.indexed) {
        await write(id, index + 1);
      }
    });
  }
}
