import 'package:drift/drift.dart';

part 'database.g.dart';

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name =>
      text().customConstraint('NOT NULL UNIQUE COLLATE NOCASE')();

  /// Id in the bundled free-exercise-db catalog. It names the thumbnail
  /// asset. Null for an exercise that the user creates.
  TextColumn get catalogId => text().nullable().unique()();

  /// free-exercise-db muscle key, for example `chest` or `middle back`.
  TextColumn get primaryMuscle => text().nullable()();

  /// free-exercise-db equipment key, for example `machine` or `dumbbell`.
  TextColumn get equipment => text().nullable()();

  /// File name of the user photo inside the app photo directory. A file name,
  /// not a path, because the directory changes between installs.
  TextColumn get photoFile => text().nullable()();

  /// How to do the exercise. Null means "never set", so the app can fill it
  /// from the catalog. An empty string is a description that the user
  /// cleared, and the app keeps it empty.
  TextColumn get description => text().nullable()();

  /// free-exercise-db keys of the secondary muscles, joined by
  /// [muscleKeySeparator]. Read it with [ExerciseMuscles.secondaryMuscleKeys].
  /// Null means "never set", so the app can fill it from the catalog. An
  /// empty string means no secondary muscles.
  TextColumn get secondaryMuscles => text().nullable()();
}

/// Joins the muscle keys in [Exercises.secondaryMuscles]. No
/// free-exercise-db key contains it.
const muscleKeySeparator = ',';

/// Value of [Exercises.secondaryMuscles] for [keys].
String encodeMuscleKeys(Iterable<String> keys) => keys.join(muscleKeySeparator);

extension ExerciseMuscles on Exercise {
  /// The secondary muscle keys, empty when there are none or when they were
  /// never set.
  List<String> get secondaryMuscleKeys {
    final encoded = secondaryMuscles;
    if (encoded == null || encoded.isEmpty) return const [];
    return encoded.split(muscleKeySeparator);
  }
}

class Plans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

class PlanDays extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId =>
      integer().references(Plans, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get name => text()();
  TextColumn get focus => text().withDefault(const Constant(''))();
}

class PlanExercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get dayId =>
      integer().references(PlanDays, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get position => integer()();
  IntColumn get targetSets => integer().nullable()();
  IntColumn get targetReps => integer().nullable()();
  IntColumn get targetDurationSeconds => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  RealColumn get targetWeightKg => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class WorkoutSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planDayId => integer().nullable().references(
    PlanDays,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get planName => text()();
  TextColumn get dayLabel => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// Snapshot of the plan targets at session start, so later plan edits never
/// change the history.
class SessionExercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId =>
      integer().references(WorkoutSessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get position => integer()();
  IntColumn get targetSets => integer().nullable()();
  IntColumn get targetReps => integer().nullable()();
  IntColumn get targetDurationSeconds => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  RealColumn get targetWeightKg => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// The planned exercise that this row stands in for, in this session
  /// only, when the user swapped a busy machine. Null for a planned row.
  IntColumn get replacesExerciseId =>
      integer().nullable().references(Exercises, #id)();
}

class SetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionExerciseId => integer().references(
    SessionExercises,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get setNumber => integer()();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  DateTimeColumn get completedAt => dateTime()();

  /// Rate of perceived exertion of the set, from 1 to 10 in steps of 0.5.
  /// Null when the user did not give it.
  RealColumn get rpe => real().nullable()();

  /// A short note on the set, for example `sedile 4`. Null when empty.
  TextColumn get note => text().nullable()();
}

@DriftDatabase(
  tables: [
    Exercises,
    Plans,
    PlanDays,
    PlanExercises,
    WorkoutSessions,
    SessionExercises,
    SetLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.onFirstCreate});

  /// Runs once, right after the tables are created on a fresh install.
  final Future<void> Function(AppDatabase db)? onFirstCreate;

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await onFirstCreate?.call(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(exercises, exercises.description);
      if (from < 3) await m.alterTable(_rebuildSetLogs);
      if (from < 4) await m.addColumn(exercises, exercises.secondaryMuscles);
      if (from < 5) await _addVersion5Columns(m, from);
    },
    // SQLite ships with foreign keys off; the cascades need them on.
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  /// The v3 step rebuilds `set_logs` with the current columns. The old
  /// table has no `rpe` and `note`, so the rebuild must not copy them.
  TableMigration get _rebuildSetLogs =>
      TableMigration(setLogs, newColumns: [setLogs.rpe, setLogs.note]);

  /// A database older than v3 already got `rpe` and `note` from the v3
  /// rebuild of `set_logs`.
  Future<void> _addVersion5Columns(Migrator m, int from) async {
    await m.addColumn(sessionExercises, sessionExercises.replacesExerciseId);
    if (from < 3) return;
    await m.addColumn(setLogs, setLogs.rpe);
    await m.addColumn(setLogs, setLogs.note);
  }
}
