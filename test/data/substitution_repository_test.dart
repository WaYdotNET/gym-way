import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/alternatives_repository.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/catalog.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/data/substitution_repository.dart';
import 'package:gym_way/domain/models.dart';

void main() {
  late AppDatabase db;
  late PlanRepository plans;
  late SessionRepository sessions;
  late SubstitutionRepository substitutions;
  late DateTime clock;

  // The backup test opens a second in-memory database.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    clock = DateTime(2026, 11, 2, 18);
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    plans = PlanRepository(db, now: () => clock);
    sessions = SessionRepository(db, now: () => clock);
    substitutions = SubstitutionRepository(db);
  });

  tearDown(() => db.close());

  /// Giorno 3: Squat libero 3x10, Leg Press 4x10, Leg Extension 4x10, ...
  Future<int> startLegDay() async {
    final plan = await plans.watchActivePlan().first;
    final days = await plans.watchDays(plan!.id).first;
    return sessions.startSession(days[2].id);
  }

  Future<List<SessionExerciseWithSets>> rowsOf(int sessionId) =>
      sessions.watchSessionExercises(sessionId).first;

  Future<SessionExercise> legPress(int sessionId) async {
    final rows = await rowsOf(sessionId);
    return rows.singleWhere((r) => r.exercise.name == 'Leg Press').target;
  }

  Future<Exercise> exerciseNamed(String name) =>
      plans.createExercise(name: name, muscle: 'quadriceps');

  Future<void> logSets(int sessionExerciseId, int count) async {
    for (var i = 0; i < count; i++) {
      clock = clock.add(const Duration(minutes: 2));
      await sessions.logSet(
        sessionExerciseId: sessionExerciseId,
        weightKg: 80,
        reps: 10,
      );
    }
  }

  Future<void> setTargetWeight(int sessionExerciseId, double kg) {
    final update = db.update(db.sessionExercises)
      ..where((r) => r.id.equals(sessionExerciseId));
    return update.write(SessionExercisesCompanion(targetWeightKg: Value(kg)));
  }

  /// `(name, targetSets)` of every row of the session, in order.
  Future<List<(String, int?)>> namesAndSets(int sessionId) async => [
    for (final row in await rowsOf(sessionId))
      (row.exercise.name, row.target.targetSets),
  ];

  group('replaceSessionExercise without sets', () {
    test('changes the exercise and keeps the row, position and reps', () async {
      final sessionId = await startLegDay();
      final before = await legPress(sessionId);
      final hack = await exerciseNamed('Hack squat');

      final result = await substitutions.replaceSessionExercise(
        sessionExerciseId: before.id,
        exerciseId: hack.id,
      );

      final rows = await rowsOf(sessionId);
      final after = rows[1].target;
      expect(result.sessionExerciseId, before.id);
      expect(rows[1].exercise.name, 'Hack squat');
      expect(
        (after.id, after.position, after.targetSets, after.targetReps),
        (before.id, before.position, 4, 10),
      );
    });

    test('clears the target weight', () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      await setTargetWeight(row.id, 120);
      final hack = await exerciseNamed('Hack squat');

      await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      final rows = await rowsOf(sessionId);
      expect(rows[1].target.targetWeightKg, isNull);
    });

    test('links the row to the planned exercise', () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      final hack = await exerciseNamed('Hack squat');

      await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      final rows = await rowsOf(sessionId);
      expect(rows[1].target.replacesExerciseId, row.exerciseId);
    });
  });

  test(
    'a swap leaves the plan, and the next session has the original',
    () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      final hack = await exerciseNamed('Hack squat');
      await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );
      await logSets(row.id, 1);
      await sessions.finishSession(sessionId);

      final next = await startLegDay();

      final rows = await rowsOf(next);
      expect(rows[1].exercise.name, 'Leg Press');
      expect(rows[1].target.replacesExerciseId, isNull);
    },
  );

  test(
    'after a swap the suggestion uses the last weight of the substitute',
    () async {
      final hack = await exerciseNamed('Hack squat');
      final earlier = await startLegDay();
      final earlierRow = await sessions.addExerciseToSession(earlier, hack.id);
      await sessions.logSet(
        sessionExerciseId: earlierRow,
        weightKg: 60,
        reps: 8,
      );
      await logSets((await legPress(earlier)).id, 1);
      await sessions.finishSession(earlier);
      clock = clock.add(const Duration(days: 2));
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      final suggestion = await sessions.suggestionFor(
        target: (await rowsOf(sessionId))[1].target,
        currentSessionId: sessionId,
        weightStep: 2.5,
      );

      expect((suggestion.weightKg, suggestion.reps), (60.0, 10));
    },
  );

  test('a swap after 2 of 4 sets splits the row', () async {
    final sessionId = await startLegDay();
    final row = await legPress(sessionId);
    await logSets(row.id, 2);
    final hack = await exerciseNamed('Hack squat');

    final result = await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: hack.id,
    );

    final rows = await rowsOf(sessionId);
    expect((await namesAndSets(sessionId)).sublist(0, 4), [
      ('Squat libero', 3),
      ('Leg Press', 2),
      ('Hack squat', 2),
      ('Leg Extension', 4),
    ]);
    expect(rows[1].sets.length, 2);
    expect(rows[2].target.id, result.sessionExerciseId);
    expect(rows[2].target.replacesExerciseId, row.exerciseId);
  });

  test('a swap back to the planned exercise clears the link', () async {
    final sessionId = await startLegDay();
    final row = await legPress(sessionId);
    final hack = await exerciseNamed('Hack squat');
    await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: hack.id,
    );

    await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: row.exerciseId,
    );

    final after = (await rowsOf(sessionId))[1];
    expect(after.exercise.name, 'Leg Press');
    expect(after.target.replacesExerciseId, isNull);
  });

  test('a chained swap keeps the link to the planned exercise', () async {
    final sessionId = await startLegDay();
    final row = await legPress(sessionId);
    final hack = await exerciseNamed('Hack squat');
    final smith = await exerciseNamed('Smith squat');
    await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: hack.id,
    );

    await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: smith.id,
    );

    final after = (await rowsOf(sessionId))[1];
    expect(after.exercise.name, 'Smith squat');
    expect(after.target.replacesExerciseId, row.exerciseId);
  });

  group('undo', () {
    test('restores the original row of an in-place swap', () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      await setTargetWeight(row.id, 120);
      final original = (await rowsOf(sessionId))[1].target;
      final hack = await exerciseNamed('Hack squat');
      final result = await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      await substitutions.undo(result.before);

      expect((await rowsOf(sessionId))[1].target, original);
    });

    test('removes the substitute row of a split', () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      await logSets(row.id, 2);
      final before = await namesAndSets(sessionId);
      final hack = await exerciseNamed('Hack squat');
      final result = await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      await substitutions.undo(result.before);

      expect(await namesAndSets(sessionId), before);
    });

    test('puts a moved row back in its place', () async {
      final sessionId = await startLegDay();
      final before = await namesAndSets(sessionId);
      final snapshot = await substitutions.moveSessionExerciseToEnd(
        (await legPress(sessionId)).id,
      );

      await substitutions.undo(snapshot);

      expect(await namesAndSets(sessionId), before);
    });
  });

  test('moveSessionExerciseToEnd puts the row after the last one', () async {
    final sessionId = await startLegDay();
    final row = await legPress(sessionId);

    await substitutions.moveSessionExerciseToEnd(row.id);

    final rows = await rowsOf(sessionId);
    expect(rows.last.target.id, row.id);
    expect(rows[1].exercise.name, 'Leg Extension');
  });

  group('lastSubstituteFor', () {
    test('returns the newest substitute of a finished session', () async {
      final hack = await exerciseNamed('Hack squat');
      final smith = await exerciseNamed('Smith squat');
      for (final substitute in [hack, smith]) {
        final sessionId = await startLegDay();
        final row = await legPress(sessionId);
        await substitutions.replaceSessionExercise(
          sessionExerciseId: row.id,
          exerciseId: substitute.id,
        );
        await logSets(row.id, 1);
        await sessions.finishSession(sessionId);
        clock = clock.add(const Duration(days: 2));
      }
      final legPressId = (await legPress(await startLegDay())).exerciseId;

      expect(await substitutions.lastSubstituteFor(legPressId), smith.id);
    });

    test('ignores the open session', () async {
      final sessionId = await startLegDay();
      final row = await legPress(sessionId);
      final hack = await exerciseNamed('Hack squat');
      await substitutions.replaceSessionExercise(
        sessionExerciseId: row.id,
        exerciseId: hack.id,
      );

      expect(await substitutions.lastSubstituteFor(row.exerciseId), isNull);
    });
  });

  test('a backup restores the link to the planned exercise', () async {
    final root = await Directory.systemTemp.createTemp('swap_backup');
    addTearDown(() => root.delete(recursive: true));
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    final sessionId = await startLegDay();
    final row = await legPress(sessionId);
    final hack = await exerciseNamed('Hack squat');
    await substitutions.replaceSessionExercise(
      sessionExerciseId: row.id,
      exerciseId: hack.id,
    );
    final photos = ExercisePhotoStore(Directory('${root.path}/a'));
    final json = await BackupService(db, photos: photos).exportJson();

    final targetPhotos = ExercisePhotoStore(Directory('${root.path}/b'));
    await BackupService(target, photos: targetPhotos).importJson(json);

    final restored = await (target.select(
      target.sessionExercises,
    )..where((r) => r.id.equals(row.id))).getSingle();
    expect(restored.replacesExerciseId, row.exerciseId);
  });

  group('AlternativesRepository', () {
    late AlternativesRepository alternatives;

    setUp(() async {
      await insertCatalog(db, await File(catalogAsset).readAsString());
      alternatives = AlternativesRepository(
        db,
        loadAsset: (key) => File(key).readAsString(),
      );
    });

    Future<Exercise> byCatalogId(String id) => (db.select(
      db.exercises,
    )..where((e) => e.catalogId.equals(id))).getSingle();

    test('offers the curated swaps first', () async {
      final legPressExercise = await byCatalogId('Leg_Press');

      final found = await alternatives.alternativesFor(
        legPressExercise,
        excludeIds: const {},
      );

      expect(
        [for (final e in found) e.catalogId],
        ['Hack_Squat', 'Smith_Machine_Squat', 'Dumbbell_Squat'],
      );
    });

    test('drops the exercises of the session', () async {
      final legPressExercise = await byCatalogId('Leg_Press');
      final hack = await byCatalogId('Hack_Squat');

      final found = await alternatives.alternativesFor(
        legPressExercise,
        excludeIds: {hack.id},
      );

      expect(found.map((e) => e.catalogId), isNot(contains('Hack_Squat')));
      expect(found.first.catalogId, 'Smith_Machine_Squat');
    });

    test('offers the cable adduction for the adductor machine', () async {
      final adductor = await byCatalogId('Thigh_Adductor');

      final found = await alternatives.alternativesFor(
        adductor,
        excludeIds: const {},
      );

      expect([for (final e in found) e.catalogId], ['Cable_Hip_Adduction']);
    });

    test('offers gym moves of the same muscle for a user exercise', () async {
      final own = await plans.createExercise(
        name: 'Abductor Technogym',
        muscle: 'abductors',
      );

      final found = await alternatives.alternativesFor(
        own,
        excludeIds: const {},
      );

      expect([for (final e in found) e.catalogId], ['Thigh_Abductor']);
    });
  });
}
