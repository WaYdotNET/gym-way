import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Opens an in-memory database that [statements] fill at [version].
AppDatabase _openAt(int version, List<String> statements) {
  final executor = NativeDatabase.memory(
    setup: (raw) {
      if (raw.userVersion != 0) return;
      raw.execute(_v2SetLogs);
      statements.forEach(raw.execute);
      raw.userVersion = version;
    },
  );
  return AppDatabase(executor);
}

void main() {
  late AppDatabase db;

  tearDown(() => db.close());

  group('from v1', () {
    setUp(() {
      db = _openAt(1, [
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
}
