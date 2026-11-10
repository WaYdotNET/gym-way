import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';

DateTime _fixedNow() => DateTime(2026, 10, 3, 18, 30);

Future<Map<String, int>> _counts(AppDatabase db) async {
  Future<int> count(TableInfo<Table, dynamic> t) async =>
      (await db.select(t).get()).length;
  return {
    'exercises': await count(db.exercises),
    'plans': await count(db.plans),
    'planDays': await count(db.planDays),
    'planExercises': await count(db.planExercises),
    'sessions': await count(db.workoutSessions),
    'sessionExercises': await count(db.sessionExercises),
    'setLogs': await count(db.setLogs),
  };
}

const _photoBytes = [0xFF, 0xD8, 0x2A, 0xFF, 0xD9];

void main() {
  late Directory root;
  late AppDatabase source;
  late AppDatabase target;
  late ExercisePhotoStore sourcePhotos;
  late ExercisePhotoStore targetPhotos;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('backup_test');
    source = AppDatabase(
      NativeDatabase.memory(),
      onFirstCreate: insertSeedPlan,
    );
    target = AppDatabase(NativeDatabase.memory());
    sourcePhotos = ExercisePhotoStore(Directory('${root.path}/source'));
    targetPhotos = ExercisePhotoStore(Directory('${root.path}/target'));
  });

  tearDown(() async {
    await source.close();
    await target.close();
    await root.delete(recursive: true);
  });

  BackupService sourceBackup() =>
      BackupService(source, photos: sourcePhotos, now: _fixedNow);

  BackupService targetBackup() => BackupService(target, photos: targetPhotos);

  test('export then import restores the same rows and set values', () async {
    final sessions = SessionRepository(source, now: _fixedNow);
    final day = await source.select(source.planDays).get();
    final sessionId = await sessions.startSession(day.first.id);
    final exercises = await (source.select(
      source.sessionExercises,
    )..where((t) => t.sessionId.equals(sessionId))).get();
    await sessions.logSet(
      sessionExerciseId: exercises.first.id,
      reps: 10,
      weightKg: 32.5,
    );
    await sessions.finishSession(sessionId);

    final json = await sourceBackup().exportJson();
    await targetBackup().importJson(json);

    expect(await _counts(target), await _counts(source));
    final set = await target.select(target.setLogs).getSingle();
    expect(set.reps, 10);
    expect(set.weightKg, 32.5);
  });

  test('import of an unknown schema version throws and keeps rows', () async {
    final before = await _counts(source);

    final result = sourceBackup().importJson(
      '{"format":"gym-way-backup","schemaVersion":2}',
    );

    await expectLater(result, throwsFormatException);
    expect(await _counts(source), before);
  });

  test('export then import restores the exercise photos', () async {
    final exercise = await PlanRepository(source)
        .createExercise(name: 'Chest press');
    final fileName = await sourcePhotos.save(_photoBytes);
    await PlanRepository(source).setExercisePhoto(exercise.id, fileName);

    await targetBackup().importJson(await sourceBackup().exportJson());

    expect(await targetPhotos.fileFor(fileName).readAsBytes(), _photoBytes);
  });

  test('import without the photos key throws and keeps rows', () async {
    final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
    backup.remove('photos');
    final before = await _counts(source);

    final result = sourceBackup().importJson(jsonEncode(backup));

    await expectLater(result, throwsFormatException);
    expect(await _counts(source), before);
  });

  test('import of an old backup with isWarmup keeps the set', () async {
    final sessions = SessionRepository(source, now: _fixedNow);
    final day = await source.select(source.planDays).get();
    final sessionId = await sessions.startSession(day.first.id);
    final exercise = await (source.select(
      source.sessionExercises,
    )..where((t) => t.sessionId.equals(sessionId))).get();
    await sessions.logSet(
      sessionExerciseId: exercise.first.id,
      reps: 10,
      weightKg: 20,
    );
    final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
    final setRow = (backup['setLogs'] as List).single as Map;
    setRow['isWarmup'] = true;

    await targetBackup().importJson(jsonEncode(backup));

    final set = await target.select(target.setLogs).getSingle();
    expect((set.setNumber, set.weightKg, set.reps), (1, 20.0, 10));
  });

  test(
    'import of an old backup without secondaryMuscles keeps the exercise',
    () async {
      final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
      final row = (backup['exercises'] as List).first as Map;
      row.remove('secondaryMuscles');

      await targetBackup().importJson(jsonEncode(backup));

      final query = target.select(target.exercises)
        ..where((e) => e.id.equals(row['id'] as int));
      final exercise = await query.getSingle();
      expect((exercise.name, exercise.secondaryMuscles), (row['name'], null));
    },
  );

  test('import of a row with a wrong type throws and keeps rows', () async {
    final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
    final plan = (backup['plans'] as List).single as Map;
    plan['name'] = 42;
    final before = await _counts(source);

    final result = sourceBackup().importJson(jsonEncode(backup));

    await expectLater(
      result,
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          'Backup non valido',
        ),
      ),
    );
    expect(await _counts(source), before);
  });

  test('import of a list with a non-object row throws', () async {
    final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
    (backup['plans'] as List).add('not a row');

    final result = targetBackup().importJson(jsonEncode(backup));

    await expectLater(result, throwsFormatException);
  });

  test('import deletes the photos no exercise references', () async {
    final orphan = await targetPhotos.save(_photoBytes);

    await targetBackup().importJson(await sourceBackup().exportJson());

    expect(await targetPhotos.fileFor(orphan).exists(), isFalse);
  });

  test('import keeps the photos the imported exercises reference', () async {
    final exercise = await PlanRepository(source)
        .createExercise(name: 'Chest press');
    final fileName = await sourcePhotos.save(_photoBytes);
    await PlanRepository(source).setExercisePhoto(exercise.id, fileName);
    await targetPhotos.save(const [0x01]);

    await targetBackup().importJson(await sourceBackup().exportJson());

    final files = await Directory('${root.path}/target').list().toList();
    expect(files.map((f) => f.uri.pathSegments.last), [fileName]);
  });

  group('preview', () {
    test('reads the export date and the finished sessions', () async {
      final sessions = SessionRepository(source, now: _fixedNow);
      final day = await source.select(source.planDays).get();
      final finished = await sessions.startSession(day.first.id);
      final exercises = await (source.select(
        source.sessionExercises,
      )..where((t) => t.sessionId.equals(finished))).get();
      await sessions.logSet(sessionExerciseId: exercises.first.id, reps: 10);
      await sessions.finishSession(finished);
      await sessions.startSession(day.first.id);

      final preview = await targetBackup().preview(
        await sourceBackup().exportJson(),
      );

      expect(
        (preview.exportedAt, preview.sessionCount),
        (DateTime(2026, 10, 3, 18, 30), 1),
      );
    });

    test('throws for a document that import refuses', () async {
      final result = targetBackup().preview(
        '{"format":"gym-way-backup","schemaVersion":2}',
      );

      await expectLater(result, throwsFormatException);
    });

    test('throws for an export date that is not a date', () async {
      final backup = jsonDecode(await sourceBackup().exportJson()) as Map;
      backup['exportedAt'] = 'ieri';

      final result = targetBackup().preview(jsonEncode(backup));

      await expectLater(result, throwsFormatException);
    });
  });
}
