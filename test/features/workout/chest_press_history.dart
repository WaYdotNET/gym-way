import 'dart:io';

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
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'recording_rest_alarm.dart';

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

/// An in-memory seed database where the tests finish chest press sessions
/// on chosen November days, and a widget host with the app scope.
class ChestPressHistory {
  ChestPressHistory._(this.db, this.settings);

  /// A fresh database with the seed plan and default settings.
  static Future<ChestPressHistory> create() async {
    final db = AppDatabase(
      NativeDatabase.memory(),
      onFirstCreate: insertSeedPlan,
    );
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final settings = await AppSettings.load(SharedPreferencesAsync());
    return ChestPressHistory._(db, settings);
  }

  final AppDatabase db;
  final AppSettings settings;
  DateTime _clock = DateTime(2026, 11, 1, 18);
  late final sessions = SessionRepository(db, now: () => _clock);

  /// Starts Giorno 1 of the seed plan on the November [day] and returns its
  /// first exercise, chest press with the target 4x10 @ 30 kg.
  Future<SessionExercise> startChestPress(int day) async {
    _clock = DateTime(2026, 11, day, 18);
    final plans = PlanRepository(db);
    final plan = await plans.watchActivePlan().first;
    final days = await plans.watchDays(plan!.id).first;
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

  /// Pumps [body] in an Italian app with the app scope, and lets drift
  /// answer its queries.
  Future<void> pump(WidgetTester tester, Widget body) async {
    await tester.pumpWidget(_host(body));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  Widget _host(Widget body) {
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
        home: Scaffold(body: body),
      ),
    );
  }
}
