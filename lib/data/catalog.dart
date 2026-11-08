import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';
import 'generated_image_overrides.dart';
import 'seed.dart';

/// Exercise catalog built by `tool/fetch_exercise_catalog.dart` from
/// free-exercise-db.
const catalogAsset = 'assets/exercise_catalog.json';

/// Start position image of a catalog exercise: the generated PNG when the
/// exercise has one, else the free-exercise-db JPG.
String catalogImageAsset(String catalogId) {
  final generatedName = generatedImageOverrides[catalogId];
  if (generatedName != null) {
    return 'assets/exercises/${generatedName}_male.png';
  }
  return 'assets/exercises/$catalogId.jpg';
}

/// End position image of a catalog exercise. A generated image has no
/// separate end pose, so it is reused. Some JPG entries have no end image.
String catalogEndImageAsset(String catalogId) {
  final generatedName = generatedImageOverrides[catalogId];
  if (generatedName != null) {
    return 'assets/exercises/${generatedName}_male.png';
  }
  return 'assets/exercises/${catalogId}_1.jpg';
}

/// Inserts the catalog exercises from [catalogJson], a list of
/// `{"id", "name", "muscle", "equipment", "description"}` objects.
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
    description: Value(entry['description'] as String?),
  );
}

/// Fills the NULL descriptions of exercises with a catalog id: the Italian
/// seed text when there is one, else the catalog text. [loadCatalog] runs only
/// when such a row exists, so a normal launch does not parse the catalog.
///
/// Exercises without a catalog id stay NULL, because no text can match them.
Future<void> fillMissingDescriptions(
  AppDatabase db, {
  required Future<String> Function() loadCatalog,
}) async {
  final missing = await _withoutDescription(db);
  if (missing.isEmpty) return;
  final catalog = _catalogDescriptions(await loadCatalog());
  await db.transaction(() async {
    for (final exercise in missing) {
      final text =
          seedDescriptions[exercise.catalogId] ?? catalog[exercise.catalogId];
      if (text != null) await _setDescription(db, exercise.id, text);
    }
  });
}

Future<List<Exercise>> _withoutDescription(AppDatabase db) {
  final query = db.select(db.exercises)
    ..where((e) => e.description.isNull() & e.catalogId.isNotNull());
  return query.get();
}

Map<String, String> _catalogDescriptions(String catalogJson) {
  final entries = (jsonDecode(catalogJson) as List)
      .cast<Map<String, dynamic>>();
  return {
    for (final entry in entries)
      if (entry['description'] case final String text)
        entry['id'] as String: text,
  };
}

Future<void> _setDescription(AppDatabase db, int id, String text) {
  final update = db.update(db.exercises)..where((e) => e.id.equals(id));
  return update.write(ExercisesCompanion(description: Value(text)));
}
