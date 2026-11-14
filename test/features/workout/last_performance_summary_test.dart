import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app_scope.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/features/workout/last_performance_summary.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'recording_rest_alarm.dart';

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late AppSettings settings;
  late DateTime clock;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    clock = DateTime(2026, 11, 1, 18);
    sessions = SessionRepository(db, now: () => clock);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  /// Starts Giorno 1 of the seed plan on the November [day] and returns its
  /// first exercise, chest press with the target 4x10 @ 30 kg.
  Future<SessionExercise> startChestPress(int day) async {
    clock = DateTime(2026, 11, day, 18);
    final plan = await PlanRepository(db).watchActivePlan().first;
    final days = await PlanRepository(db).watchDays(plan!.id).first;
    final sessionId = await sessions.startSession(days.first.id);
    return (await sessions.watchSessionExercises(sessionId).first).first.target;
  }

  /// Logs chest press at [weightKg], one set per entry of [reps], on the
  /// November [day], and finishes the session.
  Future<void> finishChestPress(
    int day,
    double weightKg,
    List<int> reps,
  ) async {
    final target = await startChestPress(day);
    for (final count in reps) {
      await sessions.logSet(
        sessionExerciseId: target.id,
        weightKg: weightKg,
        reps: count,
      );
    }
    await sessions.finishSession(target.sessionId);
  }

  Widget buildSummary(SessionExercise target) {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    return AppScope(
      db: db,
      plans: PlanRepository(db),
      sessions: sessions,
      backup: BackupService(db, photos: photos),
      effects: _NoEffects(),
      photos: photos,
      settings: settings,
      restTimer: RestTimer(RecordingRestAlarm()),
      workoutPlace: WorkoutPlace(),
      child: MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LastPerformanceSummary(target)),
      ),
    );
  }

  /// Pumps the summary and lets drift answer its queries.
  Future<void> pumpSummary(WidgetTester tester, SessionExercise target) async {
    await tester.pumpWidget(buildSummary(target));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  testWidgets('a missed target shows the last increase and says to hold', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await finishChestPress(1, 27.5, [10, 10, 10, 10]);
      await finishChestPress(3, 30, [10, 10, 10, 10]);
      await finishChestPress(8, 30, [10, 9, 8, 8]);
      return startChestPress(14);
    });

    await pumpSummary(tester, target!);

    expect(
      find.text('Ultima volta (dom 8 nov): 30×10 · 30×9 · 30×8 · 30×8'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Peso aumentato a 30 kg il 3 nov (da 27,5) · 2 allenamenti a questo '
        'peso',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Resta a 30 kg finché non completi 4×10 (ultima: 10 · 9 · 8 · 8)',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
  });

  testWidgets('a reached target says to go up by the weight step', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await finishChestPress(3, 30, [10, 10, 10, 10]);
      await finishChestPress(8, 30, [10, 10, 10, 10]);
      return startChestPress(14);
    });

    await pumpSummary(tester, target!);

    expect(find.text('30 kg da 2 allenamenti'), findsOneWidget);
    expect(
      find.text(
        'Oggi puoi salire a 32,5 kg: la volta scorsa hai completato 4×10',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
  });
}
