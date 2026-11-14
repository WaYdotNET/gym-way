import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/data/session_summary_repository.dart';
import 'package:gym_way/domain/session_summary.dart';

void main() {
  late AppDatabase db;
  late SessionSummaryRepository summaries;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    summaries = SessionSummaryRepository(db);
  });

  tearDown(() => db.close());

  Future<int> addExercise(String name) =>
      db.into(db.exercises).insert(ExercisesCompanion.insert(name: name));

  /// A session that starts on the November [day] at 18:00 with one set of
  /// [exerciseId] at [weightKg] × 10, finished 48 minutes later unless
  /// [finished] is false.
  Future<int> addSession(
    int day,
    int exerciseId,
    double weightKg, {
    bool finished = true,
  }) async {
    final start = DateTime(2026, 11, day, 18);
    final sessionId = await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            planName: 'Scheda',
            dayLabel: 'Giorno 1',
            startedAt: start,
            finishedAt: Value(
              finished ? start.add(const Duration(minutes: 48)) : null,
            ),
          ),
        );
    final sessionExerciseId = await db
        .into(db.sessionExercises)
        .insert(
          SessionExercisesCompanion.insert(
            sessionId: sessionId,
            exerciseId: exerciseId,
            position: 0,
          ),
        );
    await db
        .into(db.setLogs)
        .insert(
          SetLogsCompanion.insert(
            sessionExerciseId: sessionExerciseId,
            setNumber: 1,
            reps: const Value(10),
            weightKg: Value(weightKg),
            completedAt: start.add(const Duration(minutes: 5)),
          ),
        );
    return sessionId;
  }

  Future<List<ExerciseComparison>> comparisonsOf(int sessionId) async {
    final sessions = SessionRepository(db);
    final session = await sessions.getSession(sessionId);
    final exercises = await sessions.watchSessionExercises(sessionId).first;
    return summaries.comparisonsFor(session, exercises);
  }

  test(
    'only finished sessions that started before the workout count',
    () async {
      final chestPress = await addExercise('Chest press');
      await addSession(2, chestPress, 30);
      await addSession(5, chestPress, 32.5);
      await addSession(9, chestPress, 45, finished: false);
      final today = await addSession(12, chestPress, 35);
      await addSession(14, chestPress, 50);

      final comparisons = await comparisonsOf(today);

      final earlier = comparisons.single.earlier;
      expect(
        [for (final point in earlier) (point.date, point.maxWeightKg)],
        [(DateTime(2026, 11, 2, 18), 30.0), (DateTime(2026, 11, 5, 18), 32.5)],
      );
    },
  );

  test('the sets of the workout itself are the today point', () async {
    final chestPress = await addExercise('Chest press');
    await addSession(2, chestPress, 30);
    final today = await addSession(12, chestPress, 35);

    final comparisons = await comparisonsOf(today);

    expect(comparisons.single.today.maxWeightKg, 35);
  });

  test('sets of other exercises do not count', () async {
    final chestPress = await addExercise('Chest press');
    final legPress = await addExercise('Leg press');
    await addSession(2, legPress, 120);
    final today = await addSession(12, chestPress, 35);

    final comparisons = await comparisonsOf(today);

    expect(comparisons.single.earlier, isEmpty);
  });
}
