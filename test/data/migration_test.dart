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

void main() {
  late AppDatabase db;

  setUp(() {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        if (raw.userVersion != 0) return;
        raw.execute(_v1Exercises);
        raw.execute(
          "INSERT INTO exercises (name, catalog_id) "
          "VALUES ('Chest press', 'Leverage_Chest_Press')",
        );
        raw.userVersion = 1;
      },
    );
    db = AppDatabase(executor);
  });

  tearDown(() => db.close());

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
}
