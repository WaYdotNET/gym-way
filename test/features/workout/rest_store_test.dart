import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/features/workout/rest_store.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  group('restSessionIsOpen', () {
    late AppDatabase db;
    late SessionRepository sessions;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
      sessions = SessionRepository(db, now: () => DateTime(2026, 10, 4, 18));
    });

    tearDown(() => db.close());

    /// A rest after the first exercise of a new Giorno 1 session.
    Future<RestState> restOfNewSession() async {
      final plans = PlanRepository(db);
      final plan = await plans.watchActivePlan().first;
      final day = (await plans.watchDays(plan!.id).first).first;
      final sessionId = await sessions.startSession(day.id);
      final exercises = await sessions.watchSessionExercises(sessionId).first;
      return RestState(
        sessionId: sessionId,
        sessionExerciseId: exercises.first.target.id,
        exerciseName: 'Chest press',
        endsAt: DateTime(2026, 10, 4, 18, 1),
        totalSeconds: 60,
      );
    }

    test('the rest of an open session is live', () async {
      final rest = await restOfNewSession();

      expect(await restSessionIsOpen(db, rest), isTrue);
    });

    test('the rest of a finished session is not live', () async {
      final rest = await restOfNewSession();
      await sessions.logSet(
        sessionExerciseId: rest.sessionExerciseId,
        weightKg: 30,
        reps: 10,
      );

      final finished = await sessions.finishSession(rest.sessionId);

      expect(finished, isTrue);
      expect(await restSessionIsOpen(db, rest), isFalse);
    });

    test('the rest of a deleted session is not live', () async {
      final rest = await restOfNewSession();

      await sessions.deleteSession(rest.sessionId);

      expect(await restSessionIsOpen(db, rest), isFalse);
    });
  });

  test('an unreadable stored rest loads as no rest', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = SharedPreferencesAsync();
    await prefs.setString('activeRest', '{not json');

    final saved = await RestStore(prefs).load();

    expect(saved, isNull);
  });
}
