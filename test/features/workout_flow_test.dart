import 'dart:io';

import 'package:circular_countdown_timer/circular_countdown_timer.dart';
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

  Future<void> startGiorno1(WidgetTester tester, WorkoutLayout layout) async {
    await tester.runAsync(() => settings.setWorkoutLayout(layout));
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tester.tap(find.text('Inizia').first);
    await settle(tester);
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  /// A Pixel 7 screen: 1080 × 2400 pixels at 2.625 pixels per point.
  void usePhoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
  }

  Future<void> expectCardsFitAtTextScale(
    WidgetTester tester,
    double scale,
  ) async {
    usePhoneScreen(tester);
    await tester.runAsync(() => settings.setTextScale(scale));

    await startGiorno1(tester, WorkoutLayout.cards);
    expect(find.byType(GridView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Chest press'));
    await settle(tester);

    expect(find.text('1/9'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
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

  testWidgets('the idle rest bar shows the rest time of the next exercise '
      'and Avvia starts the countdown', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    expect(find.text("Recupero 1'"), findsOneWidget);
    expect(find.byType(CircularCountDownTimer), findsNothing);

    await tester.tap(find.text('Avvia'));
    await tester.pump();

    expect(find.byType(CircularCountDownTimer), findsOneWidget);
    expect(find.text('Salta'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a rest that runs to the end alerts and the bar goes back to '
      'idle', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tester.tap(find.text('Avvia'));
    await tester.pump();

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(effects.calls, contains('alertRestFinished'));
    expect(find.text("Recupero 1'"), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a skipped rest does not alert', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tester.tap(find.text('Avvia'));
    await tester.pump();

    await tester.tap(find.text('Salta'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 61));

    expect(effects.calls, isNot(contains('alertRestFinished')));
    expect(find.text("Recupero 1'"), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('in the focus view the rest bar follows the shown exercise', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.cards);

    await tester.tap(find.text('Banca piana con manubri'));
    await settle(tester);
    expect(find.text('Recupero 1\'30"'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await settle(tester);
    expect(find.text("Recupero 1'"), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the text size chosen in the settings applies to the whole app '
      'and persists', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    await tester.tap(find.byIcon(Icons.settings));
    await settle(tester);
    await tester.tap(find.text('Molto grande'));
    await settle(tester);

    final textElement = tester.element(find.text('Dimensione testo'));
    expect(MediaQuery.textScalerOf(textElement).scale(1), 1.4);
    final reloaded = await tester.runAsync(
      () => AppSettings.load(SharedPreferencesAsync()),
    );
    expect(reloaded!.textScale.value, 1.4);
    await unmount(tester);
  });

  testWidgets('the cards fit a phone screen at the normal text size', (
    tester,
  ) async {
    await expectCardsFitAtTextScale(tester, 1.0);
  });

  testWidgets('the cards fit a phone screen at the largest text size', (
    tester,
  ) async {
    await expectCardsFitAtTextScale(tester, 1.4);
  });
}
