import 'package:drift/drift.dart';

import '../domain/models.dart';
import 'database.dart';
import 'plan_repository.dart';

const _planName = 'Plus B Riccione';
const _planNotes =
    'Istruttore: Michele.\n'
    '3 volte a settimana, total body.\n'
    'Fare una serie di avvicinamento per gli esercizi iniziali, '
    'per ogni gruppo muscolare.';

/// Catalog fields come from free-exercise-db and are copied here, so the
/// seed does not depend on the catalog asset.
typedef _SeedExercise = ({
  String name,
  String catalogId,
  String muscle,
  String equipment,
});

typedef _SeedDay = ({
  String name,
  String focus,
  List<(_SeedExercise, ExerciseTarget)> exercises,
});

/// The paper plan. Sheet notation `1'` = 60 s, `1,3'` = 90 s.
const List<_SeedDay> _days = [
  (
    name: 'Giorno 1',
    focus: 'Petto, Spalle, Tricipiti',
    exercises: [
      (
        (
          name: 'Chest press',
          catalogId: 'Leverage_Chest_Press',
          muscle: 'chest',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60, weightKg: 30),
      ),
      (
        (
          name: 'Shoulder press',
          catalogId: 'Leverage_Shoulder_Press',
          muscle: 'shoulders',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60, weightKg: 15),
      ),
      (
        (
          name: 'Banca piana con manubri',
          catalogId: 'Dumbbell_Bench_Press',
          muscle: 'chest',
          equipment: 'dumbbell',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 90, weightKg: 7),
      ),
      (
        (
          name: 'Push Down con Corda',
          catalogId: 'Triceps_Pushdown_-_Rope_Attachment',
          muscle: 'triceps',
          equipment: 'cable',
        ),
        ExerciseTarget(
          sets: 4,
          reps: 10,
          restSeconds: 60,
          weightKg: 10,
          notes: 'Peso scheda: 10/15 kg',
        ),
      ),
      (
        (
          name: 'Pectoral Machine',
          catalogId: 'Butterfly',
          muscle: 'chest',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 90, weightKg: 15),
      ),
      (
        (
          name: 'French Press',
          catalogId: 'Lying_Triceps_Press',
          muscle: 'triceps',
          equipment: 'e-z curl bar',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60, weightKg: 6),
      ),
      (
        (
          name: 'Lento avanti con Manubri',
          catalogId: 'Dumbbell_Shoulder_Press',
          muscle: 'shoulders',
          equipment: 'dumbbell',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 90, weightKg: 4),
      ),
      (
        (
          name: 'Alzate Frontali',
          catalogId: 'Front_Dumbbell_Raise',
          muscle: 'shoulders',
          equipment: 'dumbbell',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60, weightKg: 6),
      ),
      (
        (
          name: 'Alzate laterali con macchina',
          catalogId: 'Cable_Seated_Lateral_Raise',
          muscle: 'shoulders',
          equipment: 'cable',
        ),
        ExerciseTarget(weightKg: 6),
      ),
    ],
  ),
  (
    name: 'Giorno 2',
    focus: 'Schiena, Bicipiti, Addominali',
    exercises: [
      (
        (
          name: 'Lat machine presa prona',
          catalogId: 'Wide-Grip_Lat_Pulldown',
          muscle: 'lats',
          equipment: 'cable',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Curl con Manubri',
          catalogId: 'Dumbbell_Bicep_Curl',
          muscle: 'biceps',
          equipment: 'dumbbell',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Pulley',
          catalogId: 'Seated_Cable_Rows',
          muscle: 'middle back',
          equipment: 'cable',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Lat Machine presa supina, con focus sul bicipite',
          catalogId: 'Underhand_Cable_Pulldowns',
          muscle: 'lats',
          equipment: 'cable',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Bicipiti con bilanciere a Z',
          catalogId: 'EZ-Bar_Curl',
          muscle: 'biceps',
          equipment: 'e-z curl bar',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Macchina Addominali',
          catalogId: 'Ab_Crunch_Machine',
          muscle: 'abdominals',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 3, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Leg raises',
          catalogId: 'Flat_Bench_Lying_Leg_Raise',
          muscle: 'abdominals',
          equipment: 'body only',
        ),
        ExerciseTarget(sets: 3, reps: 10, restSeconds: 90),
      ),
      (
        (
          name: 'Crunch Obliquo',
          catalogId: 'Oblique_Crunches',
          muscle: 'abdominals',
          equipment: 'body only',
        ),
        ExerciseTarget(),
      ),
    ],
  ),
  (
    name: 'Giorno 3',
    focus: 'Gambe',
    exercises: [
      (
        (
          name: 'Squat libero',
          catalogId: 'Barbell_Squat',
          muscle: 'quadriceps',
          equipment: 'barbell',
        ),
        ExerciseTarget(sets: 3, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Leg Press',
          catalogId: 'Leg_Press',
          muscle: 'quadriceps',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Leg Extension',
          catalogId: 'Leg_Extensions',
          muscle: 'quadriceps',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Adductor Machine',
          catalogId: 'Thigh_Adductor',
          muscle: 'adductors',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Leg curl',
          catalogId: 'Seated_Leg_Curl',
          muscle: 'hamstrings',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Abductor Machine',
          catalogId: 'Thigh_Abductor',
          muscle: 'abductors',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 4, reps: 10, restSeconds: 60),
      ),
      (
        (
          name: 'Calf',
          catalogId: 'Standing_Calf_Raises',
          muscle: 'calves',
          equipment: 'machine',
        ),
        ExerciseTarget(sets: 3, reps: 10, restSeconds: 90),
      ),
      (
        (
          name: 'Camminata di defaticamento',
          catalogId: 'Walking_Treadmill',
          muscle: 'quadriceps',
          equipment: 'machine',
        ),
        ExerciseTarget(durationSeconds: 600),
      ),
    ],
  ),
];

/// Inserts the paper plan as the active plan. Runs on first database
/// creation.
Future<void> insertSeedPlan(AppDatabase db) {
  final plans = PlanRepository(db);
  return db.transaction(() async {
    final planId = await plans.createPlan(_planName);
    final plan = await plans.getPlan(planId);
    await plans.updatePlan(plan.copyWith(notes: _planNotes, isActive: true));
    for (final day in _days) {
      await _insertDay(db, planId, day);
    }
  });
}

Future<void> _insertDay(AppDatabase db, int planId, _SeedDay day) async {
  final plans = PlanRepository(db);
  final dayId = await plans.addDay(planId, name: day.name, focus: day.focus);
  for (final (exercise, target) in day.exercises) {
    final exerciseId = await _insertExercise(db, exercise);
    await plans.savePlanExercise(
      dayId: dayId,
      exerciseId: exerciseId,
      target: target,
    );
  }
}

Future<int> _insertExercise(AppDatabase db, _SeedExercise exercise) {
  return db
      .into(db.exercises)
      .insert(
        ExercisesCompanion.insert(
          name: exercise.name,
          catalogId: Value(exercise.catalogId),
          primaryMuscle: Value(exercise.muscle),
          equipment: Value(exercise.equipment),
        ),
      );
}
