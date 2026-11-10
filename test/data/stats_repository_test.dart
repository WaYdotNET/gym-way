import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/stats_repository.dart';

/// Monday 9 November 2026, 00:00 local time.
final _week = DateTime(2026, 11, 9);

void main() {
  late AppDatabase db;
  late StatsRepository stats;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    stats = StatsRepository(db);
  });

  tearDown(() => db.close());

  Future<int> addExercise(String name, String primary, String secondary) {
    return db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            name: name,
            primaryMuscle: Value(primary),
            secondaryMuscles: Value(secondary),
          ),
        );
  }

  /// A session that starts at [start] with [sets] sets of [exerciseId],
  /// finished one hour later unless [finished] is false.
  Future<void> addSession(
    DateTime start,
    int exerciseId,
    int sets, {
    bool finished = true,
  }) async {
    final sessionId = await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            planName: 'Scheda',
            dayLabel: 'Giorno 1',
            startedAt: start,
            finishedAt: Value(
              finished ? start.add(const Duration(hours: 1)) : null,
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
    for (var i = 1; i <= sets; i++) {
      await db
          .into(db.setLogs)
          .insert(
            SetLogsCompanion.insert(
              sessionExerciseId: sessionExerciseId,
              setNumber: i,
              reps: const Value(10),
              weightKg: const Value(40),
              completedAt: start.add(Duration(minutes: i * 3)),
            ),
          );
    }
  }

  Future<List<(String, double)>> weeklyVolume() async {
    final volumes = await stats.watchWeeklyVolume(_week).first;
    return [for (final v in volumes) (v.muscle, v.sets)];
  }

  test('a set counts 1 for the primary and 0.5 for each secondary', () async {
    final bench = await addExercise(
      'Panca piana',
      'chest',
      'triceps,shoulders',
    );
    final pushdown = await addExercise('Pushdown', 'triceps', '');
    await addSession(DateTime(2026, 11, 10, 18), bench, 3);
    await addSession(DateTime(2026, 11, 12, 18), pushdown, 2);

    expect(await weeklyVolume(), [
      ('triceps', 3.5),
      ('chest', 3.0),
      ('shoulders', 1.5),
    ]);
  });

  test('a session that starts on Monday at 00:00 is in the week', () async {
    final bench = await addExercise('Panca piana', 'chest', '');
    await addSession(DateTime(2026, 11, 9), bench, 2);

    expect(await weeklyVolume(), [('chest', 2.0)]);
  });

  test('a session on the Sunday before the week is excluded', () async {
    final bench = await addExercise('Panca piana', 'chest', '');
    await addSession(DateTime(2026, 11, 8, 23, 59), bench, 2);

    expect(await weeklyVolume(), isEmpty);
  });

  test('a session on the next Monday at 00:00 is excluded', () async {
    final bench = await addExercise('Panca piana', 'chest', '');
    await addSession(DateTime(2026, 11, 16), bench, 2);

    expect(await weeklyVolume(), isEmpty);
  });

  test('the sets of an open session are excluded', () async {
    final bench = await addExercise('Panca piana', 'chest', '');
    await addSession(DateTime(2026, 11, 10, 18), bench, 2, finished: false);

    expect(await weeklyVolume(), isEmpty);
  });

  test('the sets of one exercise in two sessions add up', () async {
    final bench = await addExercise('Panca piana', 'chest', '');
    await addSession(DateTime(2026, 11, 10, 18), bench, 2);
    await addSession(DateTime(2026, 11, 13, 18), bench, 3);

    expect(await weeklyVolume(), [('chest', 5.0)]);
  });
}
