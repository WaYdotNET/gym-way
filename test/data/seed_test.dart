import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/domain/models.dart';

void main() {
  late AppDatabase db;
  late PlanRepository plans;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    plans = PlanRepository(db);
  });

  tearDown(() => db.close());

  Future<List<PlanExerciseWithName>> allSeedExercises() async {
    final plan = await plans.watchActivePlan().first;
    final days = await plans.watchDays(plan!.id).first;
    return [
      for (final day in days) ...await plans.watchDayExercises(day.id).first,
    ];
  }

  Future<PlanExercise> seedExercise(String name) async {
    final all = await allSeedExercises();
    return all.singleWhere((e) => e.exercise.name == name).target;
  }

  test('the example plan is the only plan and it is active', () async {
    final all = await plans.watchPlans().first;

    expect(all.map((p) => (p.name, p.isActive)), [('Scheda di esempio', true)]);
  });

  test('opening an existing database keeps the user plans', () async {
    final folder = await Directory.systemTemp.createTemp('gym_way_seed');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/gym_way.sqlite');
    final first = AppDatabase(
      NativeDatabase(file),
      onFirstCreate: insertSeedPlan,
    );
    final seeded = await PlanRepository(first).watchActivePlan().first;
    await PlanRepository(first).updatePlan(seeded!.copyWith(name: 'Mia'));
    await first.close();

    final reopened = AppDatabase(
      NativeDatabase(file),
      onFirstCreate: insertSeedPlan,
    );
    addTearDown(reopened.close);
    final all = await PlanRepository(reopened).watchPlans().first;

    expect(all.map((p) => p.name), ['Mia']);
  });

  test('the three days hold 9, 8 and 8 exercises', () async {
    final plan = await plans.watchActivePlan().first;
    final days = await plans.watchDays(plan!.id).first;
    final counts = await Future.wait(
      days.map((day) => plans.watchDayExercises(day.id).first),
    );

    expect(counts.map((exercises) => exercises.length), [9, 8, 8]);
  });

  test('Banca piana con manubri rests 90 seconds', () async {
    final target = await seedExercise('Banca piana con manubri');

    expect(target.restSeconds, 90);
  });

  test('Camminata di defaticamento lasts 600 seconds with no sets', () async {
    final target = await seedExercise('Camminata di defaticamento');

    expect((target.targetDurationSeconds, target.targetSets), (600, null));
  });

  test('Pulley carries its catalog id, muscle and equipment', () async {
    final all = await allSeedExercises();
    final pulley = all.singleWhere((e) => e.exercise.name == 'Pulley').exercise;

    expect(
      (pulley.catalogId, pulley.primaryMuscle, pulley.equipment),
      ('Seated_Cable_Rows', 'middle back', 'cable'),
    );
  });

  test('Alzate laterali con macchina has weight 6 and no sets', () async {
    final target = await seedExercise('Alzate laterali con macchina');

    expect((target.targetSets, target.targetWeightKg), (null, 6.0));
  });

  test('Chest press has an Italian description', () async {
    final query = db.select(db.exercises)
      ..where((e) => e.name.equals('Chest press'));

    final exercise = await query.getSingle();

    expect(exercise.description, contains('schienale'));
  });

  test('every seed exercise has a description', () async {
    final query = db.select(db.exercises)..where((e) => e.description.isNull());

    expect(await query.get(), isEmpty);
  });
}
