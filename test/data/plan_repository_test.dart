import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';

void main() {
  late AppDatabase db;
  late PlanRepository plans;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    plans = PlanRepository(db);
  });

  tearDown(() => db.close());

  Future<List<String>> names({String query = '', String? muscle}) async {
    final exercises = await plans
        .watchExercises(query: query, muscle: muscle)
        .first;
    return exercises.map((e) => e.name).toList();
  }

  group('watchExercises', () {
    test('matches a name part in any case, sorted by name', () async {
      expect(await names(query: 'LEG '), [
        'Leg curl',
        'Leg Extension',
        'Leg Press',
        'Leg raises',
      ]);
    });

    test('keeps only the given muscle', () async {
      expect(await names(muscle: 'triceps'), [
        'French Press',
        'Push Down con Corda',
      ]);
    });

    test('combines the query and the muscle filter', () async {
      expect(await names(query: 'press', muscle: 'chest'), ['Chest press']);
    });

    test('treats a percent sign as a literal character', () async {
      expect(await names(query: '%'), isEmpty);
    });
  });

  test('watchMuscles lists the distinct seed muscles in order', () async {
    expect(await plans.watchMuscles().first, [
      'abdominals',
      'abductors',
      'adductors',
      'biceps',
      'calves',
      'chest',
      'hamstrings',
      'lats',
      'middle back',
      'quadriceps',
      'shoulders',
      'triceps',
    ]);
  });

  group('createExercise', () {
    test('inserts a trimmed name with the muscle', () async {
      final created = await plans.createExercise(
        name: '  Hip thrust ',
        muscle: 'glutes',
      );

      expect((created.name, created.primaryMuscle), ('Hip thrust', 'glutes'));
    });

    test('returns an existing exercise unchanged', () async {
      final existing = await plans.createExercise(
        name: 'chest PRESS',
        muscle: 'triceps',
      );

      expect((existing.name, existing.primaryMuscle), ('Chest press', 'chest'));
    });

    test('rejects a blank name', () async {
      expect(() => plans.createExercise(name: '   '), throwsArgumentError);
    });
  });

  test('setExerciseMuscle moves the exercise to another muscle', () async {
    final exercise = await plans.createExercise(name: 'Calf');

    await plans.setExerciseMuscle(exercise.id, null);

    expect(await names(muscle: 'calves'), isEmpty);
  });

  test('setExercisePhoto stores and clears the photo file name', () async {
    final exercise = await plans.createExercise(name: 'Calf');

    await plans.setExercisePhoto(exercise.id, '1.jpg');
    final withPhoto = await plans.createExercise(name: 'Calf');
    await plans.setExercisePhoto(exercise.id, null);
    final cleared = await plans.createExercise(name: 'Calf');

    expect((withPhoto.photoFile, cleared.photoFile), ('1.jpg', null));
  });

  test('setExerciseDescription stores the trimmed text', () async {
    final exercise = await plans.createExercise(name: 'Calf');

    await plans.setExerciseDescription(exercise.id, '  Sali sulle punte.\n ');

    final stored = await plans.createExercise(name: 'Calf');
    expect(stored.description, 'Sali sulle punte.');
  });

  test('setExerciseDescription keeps a blank text as empty', () async {
    final exercise = await plans.createExercise(name: 'Calf');

    await plans.setExerciseDescription(exercise.id, '   ');

    final stored = await plans.createExercise(name: 'Calf');
    expect(stored.description, '');
  });

  group('renameExercise', () {
    Future<Exercise> legPress() => plans.createExercise(name: 'Leg Press');

    test('stores the new name', () async {
      final exercise = await legPress();

      final result = await plans.renameExercise(exercise.id, 'Pressa 45°');

      expect(result, RenameResult.done);
      expect(await names(query: 'Pressa'), ['Pressa 45°']);
    });

    test('trims the new name', () async {
      final exercise = await legPress();

      await plans.renameExercise(exercise.id, '  Pressa  ');

      expect(await names(query: 'Pressa'), ['Pressa']);
    });

    test('refuses a name another exercise already has', () async {
      final exercise = await legPress();

      final result = await plans.renameExercise(exercise.id, 'chest press');

      expect(result, RenameResult.nameTaken);
      expect(await names(query: 'Leg Press'), ['Leg Press']);
    });

    test('accepts another case of the name of the same exercise', () async {
      final exercise = await legPress();

      final result = await plans.renameExercise(exercise.id, 'leg press');

      expect(result, RenameResult.done);
      expect(await names(query: 'leg press'), ['leg press']);
    });

    test('rejects a blank name', () async {
      final exercise = await legPress();

      expect(
        () => plans.renameExercise(exercise.id, '   '),
        throwsArgumentError,
      );
    });

    test('the day exercises carry the new name', () async {
      final exercise = await plans.createExercise(name: 'Chest press');
      final plan = await plans.watchActivePlan().first;
      final day = (await plans.watchDays(plan!.id).first).first;

      await plans.renameExercise(exercise.id, 'Panca piana');

      final items = await plans.watchDayExercises(day.id).first;
      expect(items.first.exercise.name, 'Panca piana');
    });
  });

  group('watchDay', () {
    Future<PlanDay> firstDay() async {
      final plan = await plans.watchActivePlan().first;
      return (await plans.watchDays(plan!.id).first).first;
    }

    test('emits the renamed day', () async {
      final day = await firstDay();

      await plans.updateDay(day.copyWith(name: 'Lunedì'));

      expect((await plans.watchDay(day.id).first)?.name, 'Lunedì');
    });

    test('emits null once the day is deleted', () async {
      final day = await firstDay();

      await plans.deleteDay(day.id);

      expect(await plans.watchDay(day.id).first, isNull);
    });
  });

  group('reorderDays', () {
    Future<List<PlanDay>> seedDays() async {
      final plan = await plans.watchActivePlan().first;
      return plans.watchDays(plan!.id).first;
    }

    test('stores positions 1..n in the given order', () async {
      final days = await seedDays();
      final planId = days.first.planId;

      await plans.reorderDays(planId, [days[2].id, days[0].id, days[1].id]);

      final reordered = await plans.watchDays(planId).first;
      expect(reordered.map((d) => d.name), [
        'Giorno 3',
        'Giorno 1',
        'Giorno 2',
      ]);
      expect(reordered.map((d) => d.position), [1, 2, 3]);
    });

    test('leaves the days of another plan unchanged', () async {
      final days = await seedDays();
      final otherPlan = await plans.createPlan('Altra');
      final otherDay = await plans.addDay(otherPlan, name: 'A', focus: '');

      await plans.reorderDays(otherPlan, [days[2].id, otherDay]);

      final seeded = await plans.watchDays(days.first.planId).first;
      expect(seeded.map((d) => d.position), [1, 2, 3]);
      expect(seeded.map((d) => d.name), ['Giorno 1', 'Giorno 2', 'Giorno 3']);
      final other = await plans.watchDays(otherPlan).first;
      expect(other.single.position, 2);
    });
  });
}
