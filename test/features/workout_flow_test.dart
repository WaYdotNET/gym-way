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
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class RecordingEffects implements SessionEffects {
  final calls = <String>[];

  @override
  Future<void> keepScreenOn(bool on) async => calls.add('keepScreenOn($on)');

  @override
  Future<void> alertRestFinished() async => calls.add('alertRestFinished');
}

void main() {
  late AppDatabase db;
  late RecordingEffects effects;
  late AppSettings settings;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('it_IT');
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    effects = RecordingEffects();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  Widget buildApp() {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    return AppScope(
      db: db,
      plans: PlanRepository(db),
      sessions: SessionRepository(db),
      backup: BackupService(db, photos: photos),
      effects: effects,
      photos: photos,
      settings: settings,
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

  /// The focus view is taller than the test screen.
  Future<void> tapDone(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Fatto'));
    await tester.tap(find.text('Fatto'));
    await settle(tester);
  }

  testWidgets('a logged set of Giorno 1 reaches history and progress', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setWorkoutLayout(WorkoutLayout.list));
    await tester.pumpWidget(buildApp());
    await settle(tester);

    await tester.tap(find.text('Inizia').first);
    await settle(tester);

    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);

    await tapDone(tester);

    expect(find.text('1 · 30 kg × 10'), findsOneWidget);
    expect(find.text('Recupero'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text('Termina allenamento').last);
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('Storico'));
    await settle(tester);
    expect(find.text('Giorno 1 (Petto, Spalle, Tricipiti)'), findsOneWidget);

    await tester.tap(find.text('Progressi'));
    await settle(tester);
    expect(find.text('Chest press'), findsOneWidget);
    expect(effects.calls, ['keepScreenOn(true)', 'keepScreenOn(false)']);

    // Unmounting cancels the drift stream subscriptions before tearDown
    // closes the database.
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('the cards layout logs a set from the focus view of an '
      'exercise and goes back to the grid', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tester.tap(find.text('Inizia').first);
    await settle(tester);

    expect(find.byType(GridView), findsOneWidget);
    await tester.tap(find.text('Chest press'));
    await settle(tester);

    expect(find.textContaining('schienale'), findsOneWidget);
    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);

    await tapDone(tester);
    expect(find.text('1 · 30 kg × 10'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await settle(tester);
    expect(find.text('Shoulder press'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
