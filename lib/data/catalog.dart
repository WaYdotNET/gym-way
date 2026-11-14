import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';
import 'seed.dart';

/// Exercise catalog built by `tool/fetch_exercise_catalog.dart` from
/// free-exercise-db.
const catalogAsset = 'assets/exercise_catalog.json';

/// Start position image of a catalog exercise.
String catalogImageAsset(String catalogId) => 'assets/exercises/$catalogId.jpg';

/// End position image of a catalog exercise. Some entries have none.
String catalogEndImageAsset(String catalogId) =>
    'assets/exercises/${catalogId}_1.jpg';

/// Inserts the catalog exercises from [catalogJson], a list of
/// `{"id", "name", "muscle", "secondary", "equipment", "description",
/// "force", "mechanic", "level", "category"}` objects. The last four feed
/// the alternatives of a busy machine and are not stored in the database.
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
    secondaryMuscles: Value(_secondaryOf(entry)),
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

/// The encoded `secondary` keys of a catalog [entry], or null when the entry
/// has no such field.
String? _secondaryOf(Map<String, dynamic> entry) {
  final keys = entry['secondary'] as List?;
  return keys == null ? null : encodeMuscleKeys(keys.cast<String>());
}

/// Fills the NULL secondary muscles of exercises with a catalog id from the
/// catalog. [loadCatalog] runs only when such a row exists, so a normal
/// launch does not parse the catalog.
///
/// A catalog id that the catalog does not list gets an empty value, so the
/// next launch does not look for it again. Exercises without a catalog id
/// stay NULL.
Future<void> fillMissingSecondaryMuscles(
  AppDatabase db, {
  required Future<String> Function() loadCatalog,
}) async {
  final missing = await _withoutSecondaryMuscles(db);
  if (missing.isEmpty) return;
  final catalog = _catalogSecondaryMuscles(await loadCatalog());
  await db.transaction(() async {
    for (final exercise in missing) {
      final encoded = catalog[exercise.catalogId] ?? '';
      await _setSecondaryMuscles(db, exercise.id, encoded);
    }
  });
}

Future<List<Exercise>> _withoutSecondaryMuscles(AppDatabase db) {
  final query = db.select(db.exercises)
    ..where((e) => e.secondaryMuscles.isNull() & e.catalogId.isNotNull());
  return query.get();
}

Map<String, String> _catalogSecondaryMuscles(String catalogJson) {
  final entries = (jsonDecode(catalogJson) as List)
      .cast<Map<String, dynamic>>();
  return {
    for (final entry in entries)
      if (_secondaryOf(entry) case final String encoded)
        entry['id'] as String: encoded,
  };
}

Future<void> _setSecondaryMuscles(AppDatabase db, int id, String encoded) {
  final update = db.update(db.exercises)..where((e) => e.id.equals(id));
  return update.write(ExercisesCompanion(secondaryMuscles: Value(encoded)));
}
