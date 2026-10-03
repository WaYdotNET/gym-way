import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';
import 'exercise_photo_store.dart';

const _format = 'gym-way-backup';
const _schemaVersion = 1;
const _listKeys = [
  'exercises',
  'plans',
  'planDays',
  'planExercises',
  'sessions',
  'sessionExercises',
  'setLogs',
];

/// Exports and imports the whole database and the user exercise photos as
/// one JSON document.
class BackupService {
  BackupService(this.db, {required this.photos, this.now = DateTime.now});

  final AppDatabase db;
  final ExercisePhotoStore photos;
  final DateTime Function() now;

  /// Serializes every table with the drift-generated `toJson`, plus the
  /// photos as base64 keyed by file name.
  Future<String> exportJson() async {
    final exercises = await db.select(db.exercises).get();
    final photoFiles = exercises.map((e) => e.photoFile).nonNulls;
    return jsonEncode({
      'format': _format,
      'schemaVersion': _schemaVersion,
      'exportedAt': now().toUtc().toIso8601String(),
      'exercises': await _rows(db.exercises),
      'plans': await _rows(db.plans),
      'planDays': await _rows(db.planDays),
      'planExercises': await _rows(db.planExercises),
      'sessions': await _rows(db.workoutSessions),
      'sessionExercises': await _rows(db.sessionExercises),
      'setLogs': await _rows(db.setLogs),
      'photos': await photos.exportBase64(photoFiles),
    });
  }

  Future<List<Map<String, dynamic>>> _rows<T extends Table, R>(
    TableInfo<T, R> table,
  ) async {
    final rows = await db.select(table).get();
    return [for (final row in rows) (row as DataClass).toJson()];
  }

  /// Replaces all data with the backup content in one transaction, then
  /// writes the photos.
  ///
  /// Throws [FormatException] for a foreign or newer document. Any error,
  /// also a failed photo write, rolls back, so the current data stays.
  Future<void> importJson(String json) async {
    final data = _validated(json);
    final backupPhotos = (data['photos'] as Map).cast<String, String>();
    await db.transaction(() async {
      await _deleteAll();
      await _insertAll(data);
      await photos.importBase64(backupPhotos);
    });
  }

  Map<String, dynamic> _validated(String json) {
    final decoded = jsonDecode(json);
    const invalid = FormatException('Backup non valido');
    if (decoded is! Map<String, dynamic>) throw invalid;
    if (decoded['format'] != _format) throw invalid;
    if (decoded['schemaVersion'] != _schemaVersion) throw invalid;
    final hasAllLists = _listKeys.every((k) => decoded[k] is List);
    if (!hasAllLists) throw invalid;
    if (!_isPhotoMap(decoded['photos'])) throw invalid;
    return decoded;
  }

  bool _isPhotoMap(Object? photos) =>
      photos is Map && photos.values.every((v) => v is String);

  Future<void> _deleteAll() async {
    await db.delete(db.setLogs).go();
    await db.delete(db.sessionExercises).go();
    await db.delete(db.workoutSessions).go();
    await db.delete(db.planExercises).go();
    await db.delete(db.planDays).go();
    await db.delete(db.plans).go();
    await db.delete(db.exercises).go();
  }

  Future<void> _insertAll(Map<String, dynamic> data) async {
    List<Map<String, dynamic>> list(String key) =>
        (data[key] as List).cast<Map<String, dynamic>>();
    await db.batch((b) {
      b.insertAll(db.exercises, list('exercises').map(Exercise.fromJson));
      b.insertAll(db.plans, list('plans').map(Plan.fromJson));
      b.insertAll(db.planDays, list('planDays').map(PlanDay.fromJson));
      b.insertAll(
        db.planExercises,
        list('planExercises').map(PlanExercise.fromJson),
      );
      b.insertAll(
        db.workoutSessions,
        list('sessions').map(WorkoutSession.fromJson),
      );
      b.insertAll(
        db.sessionExercises,
        list('sessionExercises').map(SessionExercise.fromJson),
      );
      b.insertAll(db.setLogs, list('setLogs').map(SetLog.fromJson));
    });
  }
}
