/// Exercises with generated PNG images that replace catalog JPGs.
/// Map: catalogId → generated image base name (snake_case, without _male/_female suffix).
/// Generated images are higher quality and consistent style.
/// Exercises not in this map use the original catalog JPG images.
const Map<String, String> generatedImageOverrides = {
  'Barbell_Curl': 'barbell_curl',
  'Barbell_Squat': 'barbell_squat',
  'Cable_Crossover': 'cable_crossover',
  'Crunches': 'crunches',
  'Decline_Barbell_Bench_Press': 'decline_barbell_bench_press',
  'Dumbbell_Bench_Press': 'dumbbell_bench_press',
  'Goblet_Squat': 'goblet_squat',
  'Good_Morning': 'good_morning',
  'Hack_Squat': 'hack_squat',
  'Leg_Press': 'leg_press',
  'Plank': 'plank',
  'Preacher_Curl': 'preacher_curl',
  'Romanian_Deadlift': 'romanian_deadlift',
  'Russian_Twist': 'russian_twist',
  'Smith_Machine_Bench_Press': 'smith_machine_bench_press',
  'Smith_Machine_Squat': 'smith_machine_squat',
};
