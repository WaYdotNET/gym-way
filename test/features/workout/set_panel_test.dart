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
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/set_panel.dart';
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
  late RestTimer restTimer;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    sessions = SessionRepository(db);
    restTimer = RestTimer(RecordingRestAlarm());
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  /// Starts Giorno 1 of the seed plan and returns its first exercise,
  /// chest press with the target 4x10 @ 30 kg.
  Future<SessionExerciseWithSets> startChestPress() async {
    final plan = await PlanRepository(db).watchActivePlan().first;
    final days = await PlanRepository(db).watchDays(plan!.id).first;
    final sessionId = await sessions.startSession(days.first.id);
    return (await sessions.watchSessionExercises(sessionId).first).first;
  }

  /// Logs four 30x10 sets of chest press and finishes the session.
  Future<void> finishFourByTen() async {
    final exercise = await startChestPress();
    for (var i = 0; i < 4; i++) {
      await sessions.logSet(
        sessionExerciseId: exercise.target.id,
        weightKg: 30,
        reps: 10,
      );
    }
    await sessions.finishSession(exercise.target.sessionId);
  }

  Widget buildPanel(SessionExerciseWithSets exercise) {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    return AppScope(
      db: db,
      plans: PlanRepository(db),
      sessions: sessions,
      backup: BackupService(db, photos: photos),
      effects: _NoEffects(),
      photos: photos,
      settings: settings,
      restTimer: restTimer,
      workoutPlace: WorkoutPlace(),
      child: MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SetPanel(
            exercise: exercise,
            rest: const SizedBox.shrink(),
            onLogged: (_) {},
          ),
        ),
      ),
    );
  }

  /// Pumps the panel and lets drift answer the suggestion query.
  Future<void> pumpPanel(
    WidgetTester tester,
    SessionExerciseWithSets exercise,
  ) async {
    await tester.pumpWidget(buildPanel(exercise));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  Finder field(String text) => find.widgetWithText(TextField, text);

  /// Lets drift finish its real async work and the sheets and snack bars
  /// move.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('a reached target suggests the step of the settings', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setWeightStep(5));
    await tester.runAsync(finishFourByTen);
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(field('35'), findsOneWidget);
  });

  testWidgets('a reached target suggests the next weight', (tester) async {
    await tester.runAsync(finishFourByTen);
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(field('32,5'), findsOneWidget);
  });

  testWidgets('without history the weight is the plan target', (tester) async {
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(field('30'), findsOneWidget);
  });

  /// Logs chest press with one set per entry of [sets], weight and reps,
  /// and finishes the session.
  Future<void> finishChestPress(List<(double, int)> sets) async {
    final exercise = await startChestPress();
    for (final (weightKg, reps) in sets) {
      await sessions.logSet(
        sessionExerciseId: exercise.target.id,
        weightKg: weightKg,
        reps: reps,
      );
    }
    await sessions.finishSession(exercise.target.sessionId);
  }

  testWidgets('a reached target shows the step under the first weight', (
    tester,
  ) async {
    await tester.runAsync(finishFourByTen);
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(find.text('+2,5 kg (ultima 30×10)'), findsOneWidget);
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
  });

  testWidgets('the advice is gone once the first set is logged', (
    tester,
  ) async {
    await tester.runAsync(finishFourByTen);
    final exercise = await tester.runAsync(startChestPress);
    final logged = await tester.runAsync(() async {
      await sessions.logSet(
        sessionExerciseId: exercise!.target.id,
        weightKg: 32.5,
        reps: 10,
      );
      final all = sessions.watchSessionExercises(exercise.target.sessionId);
      return (await all.first).first;
    });
    await pumpPanel(tester, logged!);

    expect(find.text('+2,5 kg (ultima 30×10)'), findsNothing);
    expect(find.byIcon(Icons.trending_up), findsNothing);
  });

  testWidgets('a missed top set says to hold the weight', (tester) async {
    await tester.runAsync(() => finishChestPress([(32.5, 8), (30, 10)]));
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(find.text('Punta a 10 rip. (ultima 8)'), findsOneWidget);
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
  });

  testWidgets('a weight that just went up says to keep it', (tester) async {
    await tester.runAsync(finishFourByTen);
    await tester.runAsync(() => finishChestPress([(32.5, 10), (30, 10)]));
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(field('32,5'), findsOneWidget);
    expect(
      find.text("Tieni 32,5 kg: aumentato l'ultima volta"),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('without history the weight has no advice', (tester) async {
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    expect(find.byIcon(Icons.trending_up), findsNothing);
    expect(find.byIcon(Icons.pause_circle_outline), findsNothing);
    expect(find.byIcon(Icons.flag_outlined), findsNothing);
  });

  testWidgets('RPE/nota in the snack bar saves the RPE of the logged set', (
    tester,
  ) async {
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);
    await tester.tap(find.text('Fatto'));
    await settle(tester);

    await tester.tap(find.text('RPE/nota'));
    await settle(tester);
    await tester.tap(find.text('8,5'));
    await tester.tap(find.text('Salva'));
    await settle(tester);

    final sets = await tester.runAsync(
      () => sessions.watchSessionExercises(exercise.target.sessionId).first,
    );
    expect(sets!.first.sets.single.rpe, 8.5);
  });

  testWidgets('the snack bar with RPE/nota stays one line high', (
    tester,
  ) async {
    final exercise = await tester.runAsync(startChestPress);
    await pumpPanel(tester, exercise!);

    await tester.tap(find.text('Fatto'));
    await settle(tester);

    final surface = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(Material),
    );
    expect(tester.getSize(surface.first).height, 48);
  });
}
