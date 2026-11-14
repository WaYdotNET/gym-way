import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/catalog.dart';
import 'package:gym_way/data/database.dart';

/// The v1 `exercises` table, as created by the schema at version 1.
const _v1Exercises =
    'CREATE TABLE "exercises" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"name" TEXT NOT NULL UNIQUE COLLATE NOCASE, '
    '"catalog_id" TEXT NULL UNIQUE, '
    '"primary_muscle" TEXT NULL, '
    '"equipment" TEXT NULL, '
    '"photo_file" TEXT NULL)';

/// The `exercises` table of versions 2 and 3, with the `description` column.
const _v2Exercises =
    'CREATE TABLE "exercises" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"name" TEXT NOT NULL UNIQUE COLLATE NOCASE, '
    '"catalog_id" TEXT NULL UNIQUE, '
    '"primary_muscle" TEXT NULL, '
    '"equipment" TEXT NULL, '
    '"photo_file" TEXT NULL, '
    '"description" TEXT NULL)';

/// The `set_logs` table of versions 1 and 2, with the `is_warmup` column.
const _v2SetLogs =
    'CREATE TABLE "set_logs" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"session_exercise_id" INTEGER NOT NULL, '
    '"set_number" INTEGER NOT NULL, '
    '"is_warmup" INTEGER NOT NULL DEFAULT 0, '
    '"reps" INTEGER NULL, '
    '"weight_kg" REAL NULL, '
    '"duration_seconds" INTEGER NULL, '
    '"completed_at" INTEGER NOT NULL)';

/// The `set_logs` table of version 3.
const _v3SetLogs =
    'CREATE TABLE "set_logs" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"session_exercise_id" INTEGER NOT NULL, '
    '"set_number" INTEGER NOT NULL, '
    '"reps" INTEGER NULL, '
    '"weight_kg" REAL NULL, '
    '"duration_seconds" INTEGER NULL, '
    '"completed_at" INTEGER NOT NULL)';

/// The `session_exercises` table of versions 1 to 4.
const _v4SessionExercises =
    'CREATE TABLE "session_exercises" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"session_id" INTEGER NOT NULL, '
    '"exercise_id" INTEGER NOT NULL, '
    '"position" INTEGER NOT NULL, '
    '"target_sets" INTEGER NULL, '
    '"target_reps" INTEGER NULL, '
    '"target_duration_seconds" INTEGER NULL, '
    '"rest_seconds" INTEGER NULL, '
    '"target_weight_kg" REAL NULL, '
    '"notes" TEXT NOT NULL DEFAULT \'\')';

/// The `exercises` table of version 4, with the `secondary_muscles` column.
const _v4Exercises =
    'CREATE TABLE "exercises" ('
    '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
    '"name" TEXT NOT NULL UNIQUE COLLATE NOCASE, '
    '"catalog_id" TEXT NULL UNIQUE, '
    '"primary_muscle" TEXT NULL, '
    '"equipment" TEXT NULL, '
    '"photo_file" TEXT NULL, '
    '"description" TEXT NULL, '
    '"secondary_muscles" TEXT NULL)';

Future<List<String>> _columnsOf(AppDatabase db, String table) => db
    .customSelect("SELECT name FROM pragma_table_info('$table')")
    .map((row) => row.read<String>('name'))
    .get();

/// Opens an in-memory database that [statements] fill at [version].
AppDatabase _openAt(int version, List<String> statements) {
  final executor = NativeDatabase.memory(
    setup: (raw) {
      if (raw.userVersion != 0) return;
      statements.forEach(raw.execute);
      raw.userVersion = version;
    },
  );
  return AppDatabase(executor);
}

Future<Exercise> _byName(AppDatabase db, String name) {
  final query = db.select(db.exercises)..where((e) => e.name.equals(name));
  return query.getSingle();
}

void main() {
  late AppDatabase db;

  tearDown(() => db.close());

  group('from v1', () {
    setUp(() {
      db = _openAt(1, [
        _v2SetLogs,
        _v4SessionExercises,
        _v1Exercises,
        "INSERT INTO exercises (name, catalog_id) "
            "VALUES ('Chest press', 'Leverage_Chest_Press')",
      ]);
    });

    test('the v2 upgrade keeps rows and adds a NULL description', () async {
      final rows = await db.select(db.exercises).get();

      expect(rows.map((e) => (e.name, e.catalogId, e.description)), [
        ('Chest press', 'Leverage_Chest_Press', null),
      ]);
    });

    test('the v2 upgrade makes the description writable', () async {
      await db
          .update(db.exercises)
          .write(const ExercisesCompanion(description: Value('Spingi.')));

      final row = await db.select(db.exercises).getSingle();
      expect(row.description, 'Spingi.');
    });
  });

  group('from v2', () {
    setUp(() {
      db = _openAt(2, [
        _v2SetLogs,
        _v4SessionExercises,
        _v2Exercises,
        'INSERT INTO set_logs (session_exercise_id, set_number, is_warmup, '
            'reps, weight_kg, completed_at) VALUES (1, 1, 1, 10, 20.0, 0)',
      ]);
    });

    test('the v3 upgrade keeps a warm-up row as a normal set', () async {
      final row = await db.select(db.setLogs).getSingle();

      expect((row.setNumber, row.reps, row.weightKg), (1, 10, 20.0));
    });

    test('the v3 upgrade drops the is_warmup column', () async {
      final columns = await db
          .customSelect("SELECT name FROM pragma_table_info('set_logs')")
          .map((row) => row.read<String>('name'))
          .get();

      expect(columns, isNot(contains('is_warmup')));
    });
  });

  group('from v3', () {
    setUp(() {
      db = _openAt(3, [
        _v3SetLogs,
        _v4SessionExercises,
        _v2Exercises,
        "INSERT INTO exercises (name, catalog_id, primary_muscle) "
            "VALUES ('Squat', 'Barbell_Squat', 'quadriceps')",
        "INSERT INTO exercises (name, primary_muscle) "
            "VALUES ('Hip thrust', 'glutes')",
      ]);
    });

    Future<void> fillFromBundledCatalog() => fillMissingSecondaryMuscles(
      db,
      loadCatalog: () => File(catalogAsset).readAsString(),
    );

    test('the v4 upgrade adds NULL secondary muscles', () async {
      final rows = await db.select(db.exercises).get();

      expect(rows.map((e) => e.secondaryMuscles), [null, null]);
    });

    test('the fill gives a catalog exercise its secondary muscles', () async {
      await fillFromBundledCatalog();

      final squat = await _byName(db, 'Squat');
      expect(squat.secondaryMuscleKeys, [
        'calves',
        'glutes',
        'hamstrings',
        'lower back',
      ]);
    });

    test('the fill keeps NULL on a user exercise', () async {
      await fillFromBundledCatalog();

      final hipThrust = await _byName(db, 'Hip thrust');
      expect(hipThrust.secondaryMuscles, isNull);
    });
  });

  group('from v4', () {
    setUp(() {
      db = _openAt(4, [
        _v3SetLogs,
        _v4SessionExercises,
        _v4Exercises,
        'INSERT INTO session_exercises (session_id, exercise_id, position) '
            'VALUES (1, 1, 0)',
        'INSERT INTO set_logs (session_exercise_id, set_number, reps, '
            'weight_kg, completed_at) VALUES (1, 1, 10, 30.0, 0)',
      ]);
    });

    test(
      'the v5 upgrade keeps a set and gives it no RPE and no note',
      () async {
        final row = await db.select(db.setLogs).getSingle();

        expect(
          (row.reps, row.weightKg, row.rpe, row.note),
          (10, 30.0, null, null),
        );
      },
    );

    test('the v5 upgrade marks an old session row as planned', () async {
      final row = await db.select(db.sessionExercises).getSingle();

      expect(row.replacesExerciseId, isNull);
    });
  });

  test('an upgrade from v2 adds the v5 set columns once', () async {
    db = _openAt(2, [_v2SetLogs, _v4SessionExercises, _v2Exercises]);

    final columns = await _columnsOf(db, 'set_logs');

    expect(columns.where((c) => c == 'rpe' || c == 'note'), ['rpe', 'note']);
  });
}
