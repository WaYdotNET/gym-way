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
import 'package:gym_way/features/workout/open_workout.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/set_panel.dart';
import 'package:gym_way/features/workout/workout_place.dart';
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
  late RestTimer restTimer;
  late AppSettings settings;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('it_IT');
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
    effects = RecordingEffects();
    restTimer = RestTimer(effects);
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
      restTimer: restTimer,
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

  Future<void> tapDone(WidgetTester tester) async {
    await tester.tap(find.text('Fatto'));
    await settle(tester);
  }

  Finder inPanel(Finder finder) =>
      find.descendant(of: find.byType(SetPanel), matching: finder);

  Finder inAppBar(Finder finder) =>
      find.descendant(of: find.byType(AppBar), matching: finder);

  /// The set panel inside the card or row (a [container]) of [exercise].
  Finder panelOf(Type container, String exercise) => find.descendant(
    of: find.widgetWithText(container, exercise),
    matching: find.byType(SetPanel),
  );

  Future<void> startGiorno1(WidgetTester tester, WorkoutLayout layout) async {
    await tester.runAsync(() => settings.setWorkoutLayout(layout));
    await tester.pumpWidget(buildApp());
    await settle(tester);
    await tester.tap(find.text('Inizia').first);
    await settle(tester);
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database. A skipped rest leaves no pending timer.
  Future<void> unmount(WidgetTester tester) async {
    restTimer.skip();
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
    await tester.tap(find.text('Chest press').first);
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
    expect(find.byTooltip('Salta recupero'), findsOneWidget);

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
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(find.textContaining('schienale'), findsOneWidget);
    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);

    await tapDone(tester);
    expect(find.text('1 · 30 kg × 10'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await settle(tester);
    expect(panelOf(Card, 'Shoulder press'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('the panel shows the rest time of the current exercise and '
      'Fatto starts the countdown', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    expect(inPanel(find.text("Recupero 1'")), findsOneWidget);
    expect(find.byTooltip('Salta recupero'), findsNothing);

    await tapDone(tester);

    expect(find.byTooltip('Salta recupero'), findsOneWidget);
    expect(inPanel(find.text("Recupero 1'")), findsNothing);
    await unmount(tester);
  });

  testWidgets('a rest that runs to the end alerts and the panel shows the '
      'rest time again', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(effects.calls, contains('alertRestFinished'));
    expect(inPanel(find.text("Recupero 1'")), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the countdown skips the rest without an alert', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.tap(find.byTooltip('Salta recupero'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 61));

    expect(effects.calls, isNot(contains('alertRestFinished')));
    expect(inPanel(find.text("Recupero 1'")), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the rest time changes the rest that the next set '
      'starts', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);

    await tester.tap(inPanel(find.text("Recupero 1'")));
    await settle(tester);
    await tester.tap(find.text("2'"));
    await settle(tester);
    expect(inPanel(find.text("Recupero 2'")), findsOneWidget);

    await tapDone(tester);
    await tester.pump(const Duration(seconds: 61));
    expect(effects.calls, isNot(contains('alertRestFinished')));
    await tester.pump(const Duration(seconds: 60));
    await tester.pump();
    expect(effects.calls, contains('alertRestFinished'));
    await unmount(tester);
  });

  testWidgets('in the focus view the panel follows the shown exercise', (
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

  /// `Fatto` is on screen and takes the tap.
  void expectDoneReachable(WidgetTester tester) {
    final screen = Offset.zero & tester.view.physicalSize / 2.625;
    final done = tester.getRect(find.text('Fatto'));
    expect(screen.contains(done.topLeft), isTrue);
    expect(screen.contains(done.bottomRight), isTrue);
    expect(find.text('Fatto').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  Future<void> startOnPhoneAtLargestText(
    WidgetTester tester,
    WorkoutLayout layout,
  ) async {
    usePhoneScreen(tester);
    await tester.runAsync(() => settings.setTextScale(1.4));
    await startGiorno1(tester, layout);
  }

  testWidgets('the grid shows no set panel', (tester) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.cards);

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(SetPanel), findsNothing);
    expect(find.text('Fatto'), findsNothing);
    await unmount(tester);
  });

  testWidgets('Fatto is inside the focus card and reachable at the largest '
      'text size', (tester) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(find.text('1/9'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Card), matching: find.text('Fatto')),
      findsOneWidget,
    );
    expectDoneReachable(tester);
    await unmount(tester);
  });

  testWidgets('the focus card shows the set count once', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);
    await tapDone(tester);

    expect(find.textContaining('2/4'), findsOneWidget);
    expect(inPanel(find.textContaining('Serie 2/4')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('in the list Fatto is only in the expanded row', (tester) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.list);

    final chestPressRow = find.widgetWithText(ExpansionTile, 'Chest press');
    expect(
      find.descendant(of: chestPressRow, matching: find.text('Fatto')),
      findsOneWidget,
    );
    expectDoneReachable(tester);
    await unmount(tester);
  });

  const lastExercise = 'Alzate laterali con macchina';

  Future<void> expandLastRow(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text(lastExercise),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(tester);
    await tester.tap(find.text(lastExercise));
    await settle(tester);
  }

  testWidgets('expanding a list row collapses the other and shows its Fatto '
      'on screen', (tester) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.list);

    await expandLastRow(tester);

    final lastRow = find.widgetWithText(ExpansionTile, lastExercise);
    expect(
      find.descendant(of: lastRow, matching: find.text('Fatto')),
      findsOneWidget,
    );
    expectDoneReachable(tester);
    await unmount(tester);
  });

  testWidgets('a logged set keeps Fatto of the expanded row on screen', (
    tester,
  ) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.list);
    await expandLastRow(tester);
    final reps = find.widgetWithText(TextField, 'Ripetizioni');

    await tester.enterText(reps, '12');
    await tapDone(tester);
    await tester.enterText(reps, '12');
    await tapDone(tester);

    expect(find.text('2 · 6 kg × 12'), findsOneWidget);
    expectDoneReachable(tester);
    await unmount(tester);
  });

  testWidgets('the snack bar of a logged set leaves Fatto free in the focus '
      'card', (tester) async {
    usePhoneScreen(tester);
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    await tapDone(tester);

    expect(find.text('Serie registrata'), findsOneWidget);
    expectDoneReachable(tester);
    await unmount(tester);
  });

  testWidgets('the set panel stays within 190 points at the normal text '
      'size', (tester) async {
    usePhoneScreen(tester);
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(
      tester.getSize(find.byType(SetPanel)).height,
      lessThanOrEqualTo(190),
    );
    await unmount(tester);
  });

  testWidgets('a running rest shows in the app bar on the grid', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);
    await tapDone(tester);
    expect(inAppBar(find.byTooltip('Salta recupero')), findsNothing);

    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.byType(GridView), findsOneWidget);
    expect(inAppBar(find.byTooltip('Salta recupero')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the app bar countdown skips the rest without an '
      'alert', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);
    await tapDone(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(inAppBar(find.byTooltip('Salta recupero')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 61));

    expect(find.byTooltip('Salta recupero'), findsNothing);
    expect(effects.calls, isNot(contains('alertRestFinished')));
    await unmount(tester);
  });

  testWidgets('the weight and reps typed in the panel are logged', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);

    await tester.enterText(find.widgetWithText(TextField, '30'), '32,5');
    await tester.enterText(find.widgetWithText(TextField, '10'), '9');
    await tapDone(tester);

    expect(find.text('1 · 32,5 kg × 9'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Annulla in the snack bar removes the logged set', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);
    expect(find.text('1 · 30 kg × 10'), findsOneWidget);
    expect(find.text('Serie registrata'), findsOneWidget);

    await tester.tap(find.text('Annulla'));
    await settle(tester);

    expect(find.text('1 · 30 kg × 10'), findsNothing);
    expect(inPanel(find.textContaining('Serie 1/4')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('each focus card has its own set panel', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Banca piana con manubri'));
    await settle(tester);
    expect(panelOf(Card, 'Banca piana con manubri'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await settle(tester);

    expect(panelOf(Card, 'Push Down con Corda'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('in the list the row of a complete exercise stays expanded '
      'until another row expands', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);
    await tapDone(tester);
    await tapDone(tester);
    await tapDone(tester);

    expect(panelOf(ExpansionTile, 'Chest press'), findsOneWidget);
    expect(inPanel(find.textContaining('Serie 4/4')), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await tester.ensureVisible(find.text('Shoulder press'));
    await settle(tester);
    await tester.tap(find.text('Shoulder press'));
    await settle(tester);

    expect(find.byType(SetPanel), findsOneWidget);
    expect(panelOf(ExpansionTile, 'Shoulder press'), findsOneWidget);
    await unmount(tester);
  });

  Finder chestPressRest() => find.textContaining('· Chest press');

  Finder inBar(Finder finder) =>
      find.descendant(of: find.byType(OpenWorkoutBar), matching: finder);

  /// Logs a set of Chest press in its focus card, which starts a rest of
  /// 60 seconds, and goes back to the home screen.
  Future<void> restOnChestPressAndLeave(WidgetTester tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);
    await tapDone(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
  }

  testWidgets('after leaving the workout the home card and the bar show the '
      'running rest', (tester) async {
    await restOnChestPressAndLeave(tester);

    expect(find.text('Allenamento in corso'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Card), matching: chestPressRest()),
      findsOneWidget,
    );
    expect(inBar(chestPressRest()), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the home card reopens the focus card of the resting '
      'exercise with the countdown still running', (tester) async {
    await restOnChestPressAndLeave(tester);
    await tester.pump(const Duration(seconds: 30));

    await tester.tap(find.text('Allenamento in corso'));
    await settle(tester);

    expect(find.text('1/9'), findsOneWidget);
    expect(panelOf(Card, 'Chest press'), findsOneWidget);
    expect(inPanel(find.byTooltip('Salta recupero')), findsOneWidget);
    expect(inPanel(find.textContaining('00:2')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the bar on the Storico tab reopens the workout', (tester) async {
    await restOnChestPressAndLeave(tester);
    await tester.tap(find.text('Storico'));
    await settle(tester);
    expect(inBar(chestPressRest()), findsOneWidget);

    await tester.tap(find.byType(OpenWorkoutBar));
    await settle(tester);

    expect(panelOf(Card, 'Chest press'), findsOneWidget);
    expect(inPanel(find.byTooltip('Salta recupero')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the rest alerts once while the user is on the home screen', (
    tester,
  ) async {
    await restOnChestPressAndLeave(tester);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(effects.calls, [
      'keepScreenOn(true)',
      'keepScreenOn(false)',
      'alertRestFinished',
    ]);
    expect(chestPressRest(), findsNothing);
    expect(find.byType(OpenWorkoutBar), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Termina allenamento removes the bar and stops the rest', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text('Termina allenamento').last);
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.pump(const Duration(seconds: 61));

    expect(find.byType(OpenWorkoutBar), findsNothing);
    expect(find.text('Allenamento in corso'), findsNothing);
    expect(effects.calls, isNot(contains('alertRestFinished')));
    await unmount(tester);
  });

  testWidgets('a reopened workout in the list layout expands the same row', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tester.ensureVisible(find.text('Shoulder press'));
    await settle(tester);
    await tester.tap(find.text('Shoulder press'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(find.text('Riprendi'));
    await settle(tester);

    expect(find.byType(SetPanel), findsOneWidget);
    expect(panelOf(ExpansionTile, 'Shoulder press'), findsOneWidget);
    await unmount(tester);
  });
}
