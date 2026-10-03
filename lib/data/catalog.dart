import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';

/// Exercise catalog built by `tool/fetch_exercise_catalog.dart` from
/// free-exercise-db.
const catalogAsset = 'assets/exercise_catalog.json';

String catalogImageAsset(String catalogId) => 'assets/exercises/$catalogId.jpg';

/// Inserts the catalog exercises from [catalogJson], a list of
/// `{"id", "name", "muscle", "equipment"}` objects.
///
/// Rows whose name (case-insensitive) or catalog id already exist are
/// skipped, so the seed exercises keep their names.
Future<void> insertCatalog(AppDatabase db, String catalogJson) async {
  final entries = (jsonDecode(catalogJson) as List)
      .cast<Map<String, dynamic>>();
  await db.batch((batch) {
    batch.insertAll(
      db.exercises,
      entries.map(_catalogRow),
      mode: InsertMode.insertOrIgnore,
    );
  });
}

ExercisesCompanion _catalogRow(Map<String, dynamic> entry) {
  return ExercisesCompanion.insert(
    name: entry['name'] as String,
    catalogId: Value(entry['id'] as String),
    primaryMuscle: Value(entry['muscle'] as String?),
    equipment: Value(entry['equipment'] as String?),
  );
}
