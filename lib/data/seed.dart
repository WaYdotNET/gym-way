import 'package:drift/drift.dart';

import '../domain/models.dart';
import 'database.dart';
import 'plan_repository.dart';

const _planName = 'Scheda di esempio';
const _planNotes =
    'Scheda di esempio: 3 allenamenti a settimana, un giorno per gruppo '
    'muscolare.\n'
    'Fai una serie di riscaldamento per i primi esercizi di ogni gruppo '
    'muscolare.\n'
    'Modifica questa scheda o creane una nuova.';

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

/// The example plan. Sheet notation `1'` = 60 s, `1,3'` = 90 s.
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

/// Inserts the example plan as the active plan. Runs only on the first
/// database creation, so an app update never changes the user's plans.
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
          description: Value(seedDescriptions[exercise.catalogId]),
        ),
      );
}

/// Italian technique notes for the seed exercises, by catalog id. They
/// replace the English catalog text for the exercises of the example plan.
const Map<String, String> seedDescriptions = {
  'Leverage_Chest_Press': 'Siediti con la schiena ben appoggiata allo schienale e regola il sedile così che le maniglie siano all\'altezza del petto. Spingi in avanti fino a braccia quasi tese, senza bloccare i gomiti, e torna indietro lentamente. Espira mentre spingi e tieni le spalle basse, lontane dalle orecchie.',
  'Leverage_Shoulder_Press': 'Siediti con la schiena contro lo schienale e le maniglie all\'altezza delle spalle. Spingi verso l\'alto fino a braccia quasi tese, poi scendi con controllo. Espira mentre spingi e non inarcare la zona lombare.',
  'Dumbbell_Bench_Press': 'Sdraiati sulla panca piana con i piedi a terra e un manubrio per mano all\'altezza del petto. Spingi i manubri verso l\'alto fino a braccia quasi tese, poi scendi lentamente finché i gomiti sono poco sotto la panca. Espira mentre spingi e tieni le scapole strette contro la panca.',
  'Triceps_Pushdown_-_Rope_Attachment': 'In piedi davanti al cavo alto, afferra la corda con i gomiti stretti ai fianchi. Spingi la corda verso il basso fino a braccia tese e apri le mani alla fine del movimento. Risali lentamente: i gomiti restano fermi, si muovono solo gli avambracci.',
  'Butterfly': 'Siediti con la schiena contro lo schienale e regola il sedile così che le braccia siano all\'altezza del petto. Chiudi le braccia davanti al petto con i gomiti leggermente piegati, poi riaprile lentamente fino a sentire il petto in allungamento. Espira mentre chiudi.',
  'Lying_Triceps_Press': 'Sdraiati sulla panca con il bilanciere a Z tenuto a braccia tese sopra il petto. Piega solo i gomiti e porta il bilanciere verso la fronte, poi torna su a braccia tese. I gomiti restano stretti e fermi: non devono aprirsi verso l\'esterno.',
  'Dumbbell_Shoulder_Press': 'Seduto con la schiena dritta, tieni i manubri all\'altezza delle spalle con i palmi in avanti. Spingi verso l\'alto fino a braccia quasi tese, poi scendi lentamente. Espira mentre spingi e non inarcare la schiena.',
  'Front_Dumbbell_Raise': 'In piedi con un manubrio per mano davanti alle cosce. Solleva le braccia in avanti, quasi tese, fino all\'altezza delle spalle, poi scendi lentamente. Non dondolare con il busto per aiutarti: se serve, usa un peso più leggero.',
  'Cable_Seated_Lateral_Raise': 'Siediti sulla macchina con le braccia lungo i fianchi e i gomiti contro i cuscinetti. Solleva le braccia di lato fino all\'altezza delle spalle, poi scendi lentamente. Tieni le spalle basse e il busto fermo.',
  'Wide-Grip_Lat_Pulldown': 'Siediti con le cosce bloccate sotto i cuscinetti e afferra la barra con presa larga e palmi in avanti. Tira la barra verso la parte alta del petto portando i gomiti in basso, poi risali lentamente. Petto in fuori e busto quasi fermo: non tirare con la schiena all\'indietro.',
  'Dumbbell_Bicep_Curl': 'In piedi con un manubrio per mano e le braccia lungo i fianchi, palmi in avanti. Piega i gomiti e porta i manubri verso le spalle, poi scendi lentamente. I gomiti restano vicini ai fianchi e il busto non oscilla.',
  'Seated_Cable_Rows': 'Siediti con i piedi sulla pedana, le ginocchia poco piegate e la schiena dritta. Tira la maniglia verso l\'addome stringendo le scapole, poi torna avanti lentamente a braccia tese. Espira mentre tiri e non dondolare con il busto.',
  'Underhand_Cable_Pulldowns': 'Siediti alla lat machine e afferra la barra con presa stretta e palmi verso di te. Tira la barra verso il petto portando i gomiti in basso e vicini al corpo, poi risali lentamente. Concentrati sul bicipite e tieni il busto quasi fermo.',
  'EZ-Bar_Curl': 'In piedi, afferra il bilanciere a Z con i palmi in avanti e le braccia tese. Piega i gomiti e porta il bilanciere verso le spalle, poi scendi lentamente. I gomiti restano vicini ai fianchi: non usare la schiena per dare lo slancio.',
  'Ab_Crunch_Machine': 'Siediti sulla macchina con i piedi bloccati e afferra le maniglie. Fletti il busto in avanti contraendo gli addominali, poi torna indietro lentamente. Espira mentre chiudi e non tirare con le braccia.',
  'Flat_Bench_Lying_Leg_Raise': 'Sdraiati sulla panca, afferra il bordo dietro la testa e tieni le gambe tese. Solleva le gambe fino a formare un angolo retto con il busto, poi scendi lentamente senza toccare la panca. Tieni la zona lombare appoggiata e non dare slancio.',
  'Oblique_Crunches': 'Sdraiati sulla schiena con le ginocchia piegate e le mani dietro la testa. Solleva le spalle e ruota il busto, portando un gomito verso il ginocchio opposto, poi torna giù lentamente e cambia lato. Espira mentre sali e non tirare il collo con le mani.',
  'Barbell_Squat': 'Appoggia il bilanciere sulla parte alta della schiena, non sul collo, con i piedi alla larghezza delle spalle. Scendi piegando anche e ginocchia, come per sederti, fino a cosce parallele al pavimento, poi risali spingendo con i talloni. Schiena dritta e ginocchia nella direzione delle punte dei piedi.',
  'Leg_Press': 'Siediti con la schiena contro lo schienale e i piedi sulla pedana alla larghezza delle spalle. Sblocca la pedana e scendi piegando le ginocchia fino a circa 90 gradi, poi spingi con i talloni. Non bloccare le ginocchia in alto e non staccare il bacino dal sedile.',
  'Leg_Extensions': 'Siediti con la schiena contro lo schienale e il cuscinetto sopra le caviglie. Distendi le gambe fino a quasi tese, poi scendi lentamente. Tieni le mani sulle maniglie e non dare slancio.',
  'Thigh_Adductor': 'Siediti sulla macchina con la schiena appoggiata e i cuscinetti all\'interno delle ginocchia. Chiudi le gambe con un movimento controllato, poi riaprile lentamente. Espira mentre chiudi.',
  'Seated_Leg_Curl': 'Siediti con la schiena contro lo schienale, il cuscinetto sotto le caviglie e il fermo sopra le cosce. Piega le ginocchia e porta i talloni verso il sedile, poi torna su lentamente. Non staccare il bacino dal sedile.',
  'Thigh_Abductor': 'Siediti sulla macchina con la schiena appoggiata e i cuscinetti all\'esterno delle ginocchia. Apri le gambe con un movimento controllato, poi richiudile lentamente. Espira mentre apri.',
  'Standing_Calf_Raises': 'In piedi sulla macchina, con le punte dei piedi sul bordo della pedana e le spalle sotto i cuscinetti. Sali sulle punte il più in alto possibile, poi scendi lentamente sotto il livello della pedana. Tieni le ginocchia tese ma non bloccate.',
  'Walking_Treadmill': 'Cammina sul tapis roulant a passo tranquillo, per riportare il respiro e il battito alla normalità. Tieni il busto dritto e non appoggiarti alle maniglie. Alla fine fai qualche minuto di allungamento.',
};
