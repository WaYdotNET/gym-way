import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app.dart';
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
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'workout/recording_rest_alarm.dart';

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

const _dayOne = 'Giorno 1 — Petto, Spalle, Tricipiti';

void main() {
  late AppDatabase db;
  late AppSettings settings;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('it_IT');
    Intl.defaultLocale = 'it_IT';
    // HomeShell reads the app version for the update notes.
    PackageInfo.setMockInitialValues(
      appName: 'gym-way',
      packageName: 'dev.waydotnet.gym_way',
      version: '0.9.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  Widget buildApp() {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    final effects = _NoEffects();
    return AppScope(
      db: db,
      plans: PlanRepository(db),
      sessions: SessionRepository(db),
      backup: BackupService(db, photos: photos),
      effects: effects,
      photos: photos,
      settings: settings,
      restTimer: RestTimer(RecordingRestAlarm()),
      workoutPlace: WorkoutPlace(),
      child: const GymWayApp(),
    );
  }

  /// Lets drift finish its real async work and the page transitions end.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openPlan(WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tapAndSettle(tester, find.byTooltip('Schede'));
    await tapAndSettle(tester, find.text('Scheda di esempio'));
  }

  Future<void> renameInDialog(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField).first, name);
    await tapAndSettle(tester, find.text('OK'));
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  testWidgets('the day menu renames the day in the plan list', (tester) async {
    await openPlan(tester);

    await tapAndSettle(tester, find.byTooltip('Opzioni giorno').first);
    await tapAndSettle(tester, find.text('Rinomina'));
    await renameInDialog(tester, 'Lunedì');

    expect(find.text('Lunedì — Petto, Spalle, Tricipiti'), findsOneWidget);
    expect(find.text(_dayOne), findsNothing);
    await unmount(tester);
  });

  testWidgets('the day screen renames the day in its app bar', (tester) async {
    await openPlan(tester);
    await tapAndSettle(tester, find.text(_dayOne));

    await tapAndSettle(tester, find.byTooltip('Rinomina giorno'));
    await renameInDialog(tester, 'Lunedì');

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Lunedì — Petto, Spalle, Tricipiti'),
      ),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('dragging a day handle reorders the plan and the home days', (
    tester,
  ) async {
    await openPlan(tester);
    final handles = find.byTooltip('Trascina per riordinare');
    final dayOneTile = find.textContaining('Giorno 1');
    final dayThreeTile = find.textContaining('Giorno 3');
    final dropHeight =
        tester.getCenter(dayThreeTile).dy - tester.getTopLeft(dayOneTile).dy;

    await tester.timedDrag(
      handles.at(2),
      Offset(0, -dropHeight - 20),
      const Duration(milliseconds: 600),
    );
    await settle(tester);

    expect(
      tester.getTopLeft(dayThreeTile).dy,
      lessThan(tester.getTopLeft(dayOneTile).dy),
    );
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byType(BackButton));
    // Giorno 3 is now the next-day card at the top; Giorno 1 is a row in
    // "Altri giorni" further down, so the home scrolls to reach it.
    final dayOneOnHome = find.textContaining('Giorno 1');
    await tester.scrollUntilVisible(dayOneOnHome, 100);
    expect(
      tester.getTopLeft(find.textContaining('Giorno 3')).dy,
      lessThan(tester.getTopLeft(dayOneOnHome).dy),
    );
    await unmount(tester);
  });

  testWidgets('the day menu still renames the first day after a reorder', (
    tester,
  ) async {
    await openPlan(tester);
    await tester.runAsync(() async {
      final plans = PlanRepository(db);
      final plan = await plans.watchActivePlan().first;
      final days = await plans.watchDays(plan!.id).first;
      await plans.reorderDays(plan.id, [days[2].id, days[0].id, days[1].id]);
    });
    await settle(tester);

    await tapAndSettle(tester, find.byTooltip('Opzioni giorno').first);
    await tapAndSettle(tester, find.text('Rinomina'));
    await renameInDialog(tester, 'Lunedì');

    expect(find.text('Lunedì — Gambe'), findsOneWidget);
    expect(find.text(_dayOne), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a custom rest typed in the plan editor is saved', (
    tester,
  ) async {
    await openPlan(tester);
    await tapAndSettle(tester, find.text(_dayOne));
    await tapAndSettle(tester, find.text('Chest press'));

    await tapAndSettle(tester, find.text('Personalizzato…'));
    await tester.enterText(find.byType(TextField).last, '75');
    await tapAndSettle(tester, find.text('OK'));
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '1\'15"')),
      isA<ChoiceChip>().having((chip) => chip.selected, 'selected', isTrue),
    );
    await tapAndSettle(tester, find.text('Salva'));

    expect(find.textContaining('rec 1\'15"'), findsOneWidget);
    final day = await tester.runAsync(
      () => PlanRepository(db).watchDayExercises(1).first,
    );
    expect(day!.first.target.restSeconds, 75);
    await unmount(tester);
  });
}
