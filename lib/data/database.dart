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
}

class SetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionExerciseId => integer().references(
    SessionExercises,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get setNumber => integer()();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  DateTimeColumn get completedAt => dateTime()();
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await onFirstCreate?.call(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(exercises, exercises.description);
    },
    // SQLite ships with foreign keys off; the cascades need them on.
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
