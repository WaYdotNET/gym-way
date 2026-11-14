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
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/features/history/session_detail_screen.dart';
import 'package:gym_way/features/workout/exercise_focus_view.dart';
import 'package:gym_way/features/workout/open_workout.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/session_exercise_grid.dart';
import 'package:gym_way/features/workout/set_panel.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'workout/recording_rest_alarm.dart';

class RecordingEffects implements SessionEffects {
  final calls = <String>[];

  @override
  Future<void> keepScreenOn(bool on) async => calls.add('keepScreenOn($on)');
}

/// A repository whose first `logSet` fails, like a full disk.
class FailingOnceSessionRepository extends SessionRepository {
  FailingOnceSessionRepository(super.db);

  bool _failed = false;

  @override
  Future<int> logSet({
    required int sessionExerciseId,
    int? reps,
    double? weightKg,
    int? durationSeconds,
  }) {
    if (!_failed) {
      _failed = true;
      return Future.error(StateError('disk full'));
    }
    return super.logSet(
      sessionExerciseId: sessionExerciseId,
      reps: reps,
      weightKg: weightKg,
      durationSeconds: durationSeconds,
    );
  }
}

void main() {
  late AppDatabase db;
  late RecordingEffects effects;
  late RecordingRestAlarm alarm;
  late RestTimer restTimer;
  late AppSettings settings;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('it_IT');
    Intl.defaultLocale = 'it_IT';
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
    effects = RecordingEffects();
    alarm = RecordingRestAlarm();
    restTimer = RestTimer(alarm);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  Widget buildApp({SessionRepository? sessions}) {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    return AppScope(
      db: db,
      plans: PlanRepository(db),
      sessions: sessions ?? SessionRepository(db),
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

  /// The page view that swipes between the exercises. Each page also has a
  /// `TabBarView`, which is a `PageView` too, so the outermost one is it.
  Finder exercisePager() => find.byType(PageView).first;

  /// Scrolls the workout list or grid until [exercise] is on screen. The
  /// cards are tall, so the later ones are not built before the scroll.
  Future<void> scrollToExercise(WidgetTester tester, String exercise) async {
    await tester.scrollUntilVisible(
      find.text(exercise),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
  }

  /// Opens the Descrizione tab and scrolls it until [text] is on screen.
  /// The movement images come first, so the text can be below the fold.
  Future<void> showInDescription(WidgetTester tester, String text) async {
    await tester.tap(find.text('Descrizione'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.textContaining(text),
      200,
      scrollable: find
          .descendant(
            of: find.byType(TabBarView),
            matching: find.byType(Scrollable),
          )
          .last,
    );
  }

  /// Taps `Inizia` in the card of Giorno 1. Once Giorno 1 is done it is no
  /// longer the next day, so its card sits further down the home.
  Future<void> startGiorno1(WidgetTester tester, WorkoutLayout layout) async {
    await tester.runAsync(() => settings.setWorkoutLayout(layout));
    await tester.pumpWidget(buildApp());
    await settle(tester);
    final dayOne = find.textContaining('Giorno 1');
    await tester.scrollUntilVisible(dayOne, 100);
    final card = find.ancestor(of: dayOne, matching: find.byType(Card));
    await tester.tap(find.descendant(of: card, matching: find.text('Inizia')));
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
    expect(find.byType(SessionExerciseGrid), findsOneWidget);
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

    expect(find.byType(SessionExerciseGrid), findsOneWidget);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    // The description lives in its own tab, out of the way of the set input.
    expect(find.textContaining('schienale'), findsNothing);
    await showInDescription(tester, 'schienale');
    expect(find.textContaining('schienale'), findsOneWidget);
    await tester.tap(find.text('Serie'));
    await settle(tester);
    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);

    await tapDone(tester);
    final loggedSet = find.ancestor(
      of: find.byIcon(Icons.check_circle),
      matching: find.byType(InkWell),
    );
    expect(
      find.descendant(of: loggedSet, matching: find.text('30 kg × 10')),
      findsOneWidget,
    );

    await tester.drag(exercisePager(), const Offset(-600, 0));
    await settle(tester);
    expect(panelOf(ExerciseFocusPage, 'Shoulder press'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(SessionExerciseGrid), findsOneWidget);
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

  testWidgets('Fatto schedules the rest alarm of the exercise', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);

    await tapDone(tester);

    expect(alarm.scheduled?.at, restTimer.rest?.endsAt);
    expect(alarm.scheduled?.text, (
      channel: 'Fine recupero',
      title: 'Recupero finito',
      body: 'Chest press · serie successiva',
    ));
    await unmount(tester);
  });

  testWidgets('a rest that runs to the end keeps its alarm and the panel '
      'shows the rest time again', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(alarm.calls, ['schedule']);
    expect(inPanel(find.text("Recupero 1'")), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the countdown skips the rest and removes its alarm', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.tap(find.byTooltip('Salta recupero'));
    await tester.pump();

    expect(alarm.calls, ['schedule', 'cancel']);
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

    expect(restTimer.rest?.totalSeconds, 120);
    expect(alarm.scheduled?.at, restTimer.rest?.endsAt);
    await unmount(tester);
  });

  testWidgets('in the focus view the panel follows the shown exercise', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.cards);

    await tester.tap(find.text('Banca piana con manubri'));
    await settle(tester);
    expect(find.text('Recupero 1\'30"'), findsOneWidget);

    await tester.drag(exercisePager(), const Offset(-600, 0));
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

    expect(find.byType(SessionExerciseGrid), findsOneWidget);
    expect(find.byType(SetPanel), findsNothing);
    expect(find.text('Fatto'), findsNothing);
    await unmount(tester);
  });

  testWidgets('Fatto is on the focus page and reachable at the largest '
      'text size', (tester) async {
    await startOnPhoneAtLargestText(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(find.text('1/9'), findsOneWidget);
    expect(find.text('Fatto'), findsOneWidget);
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

    expect(find.byType(SessionExerciseGrid), findsOneWidget);
    expect(inAppBar(find.byTooltip('Salta recupero')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on the app bar countdown skips the rest and removes '
      'its alarm', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);
    await tapDone(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(inAppBar(find.byTooltip('Salta recupero')));
    await tester.pump();

    expect(find.byTooltip('Salta recupero'), findsNothing);
    expect(alarm.calls, ['schedule', 'cancel']);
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
    expect(
      panelOf(ExerciseFocusPage, 'Banca piana con manubri'),
      findsOneWidget,
    );

    await tester.drag(exercisePager(), const Offset(-600, 0));
    await settle(tester);

    expect(panelOf(ExerciseFocusPage, 'Push Down con Corda'), findsOneWidget);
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
    await scrollToExercise(tester, 'Shoulder press');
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

    await tester.tap(find.widgetWithText(Card, 'Riprendi'));
    await settle(tester);

    expect(find.text('1/9'), findsOneWidget);
    expect(panelOf(ExerciseFocusPage, 'Chest press'), findsOneWidget);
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

    expect(panelOf(ExerciseFocusPage, 'Chest press'), findsOneWidget);
    expect(inPanel(find.byTooltip('Salta recupero')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a rest that ends on the home screen keeps its alarm', (
    tester,
  ) async {
    await restOnChestPressAndLeave(tester);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(alarm.calls, ['schedule']);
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

    expect(find.byType(OpenWorkoutBar), findsNothing);
    expect(find.text('Allenamento in corso'), findsNothing);
    expect(alarm.calls, ['schedule', 'cancel']);
    await unmount(tester);
  });

  testWidgets('a reopened workout in the list layout expands the same row', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await scrollToExercise(tester, 'Shoulder press');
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

  Future<void> finishFromMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text('Termina allenamento').last);
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
  }

  Future<int> giorno1Id() async {
    final query = db.select(db.planDays)
      ..where((d) => d.name.equals('Giorno 1'));
    return (await query.getSingle()).id;
  }

  /// A finished Giorno 1 workout started at [startedAt], with the
  /// (weight, reps) [sets] of Chest press.
  Future<void> finishGiorno1At(
    DateTime startedAt,
    List<(double, int)> sets,
  ) async {
    final repo = SessionRepository(db, now: () => startedAt);
    final sessionId = await repo.startSession(await giorno1Id());
    final exercises = await repo.watchSessionExercises(sessionId).first;
    for (final (weight, reps) in sets) {
      await repo.logSet(
        sessionExerciseId: exercises.first.target.id,
        weightKg: weight,
        reps: reps,
      );
    }
    await repo.finishSession(sessionId);
  }

  Future<List<SessionExerciseWithSets>> openWorkoutExercises() async {
    final repo = SessionRepository(db);
    final open = await repo.watchOpenSession().first;
    return repo.watchSessionExercises(open!.id).first;
  }

  Future<void> logSets(SessionExerciseWithSets item, int count) async {
    final repo = SessionRepository(db);
    for (var i = 0; i < count; i++) {
      await repo.logSet(
        sessionExerciseId: item.target.id,
        weightKg: 30,
        reps: 10,
      );
    }
  }

  /// Logs the missing sets of every exercise of the open workout.
  Future<void> completeOpenWorkout() async {
    for (final item in await openWorkoutExercises()) {
      await logSets(item, (item.target.targetSets ?? 1) - item.sets.length);
    }
  }

  testWidgets('the sets to do show the weight that the panel proposes', (
    tester,
  ) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 11, 1, 18), [(30, 10), (30, 10)]),
    );
    await startGiorno1(tester, WorkoutLayout.cards);

    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(find.text('32,5 kg × 10'), findsNWidgets(4));
    expect(find.text('30 kg × 10'), findsNothing);
    await unmount(tester);
  });

  // The advice line shows only before the first set, so the panel is taller
  // only until the first set is logged.
  testWidgets('the set panel with the advice line stays within 230 points', (
    tester,
  ) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 11, 1, 18), [(30, 10), (30, 10)]),
    );
    await startGiorno1(tester, WorkoutLayout.cards);
    usePhoneScreen(tester);
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(find.text('+2,5 kg (ultima 30×10)'), findsOneWidget);
    expect(
      tester.getSize(find.byType(SetPanel)).height,
      lessThanOrEqualTo(230),
    );
    await unmount(tester);
  });

  Finder finishButton() =>
      find.widgetWithText(FilledButton, 'Termina allenamento');

  /// Runs [action] in the test zone, where the database work of the running
  /// app also waits, and pumps until it ends. Inside `runAsync` a write can
  /// wait for a query of the app that only a pump completes.
  Future<void> whileAppRuns(
    WidgetTester tester,
    Future<void> Function() action,
  ) async {
    final future = action();
    var done = false;
    future.whenComplete(() => done = true).ignore();
    while (!done) {
      await settle(tester);
    }
    await future;
  }

  testWidgets('Annulla also skips the rest that the set started', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.tap(find.text('Annulla'));
    await settle(tester);

    expect(find.byTooltip('Salta recupero'), findsNothing);
    expect(inPanel(find.text("Recupero 1'")), findsOneWidget);
    expect(alarm.calls, ['schedule', 'cancel']);
    await unmount(tester);
  });

  testWidgets('a refused notification permission shows a warning at the '
      'first rest only', (tester) async {
    alarm = RecordingRestAlarm(permitted: false);
    restTimer = RestTimer(alarm);
    const warning =
        "Attiva le notifiche di gym-way per l'avviso di fine recupero";
    await startGiorno1(tester, WorkoutLayout.list);

    await tapDone(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text(warning), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
    await tapDone(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    expect(find.text(warning), findsNothing);
    expect(alarm.permissionRequests, 1);
    await unmount(tester);
  });

  testWidgets('a failed save shows an error and Fatto saves again', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setWorkoutLayout(WorkoutLayout.list));
    await tester.pumpWidget(
      buildApp(sessions: FailingOnceSessionRepository(db)),
    );
    await settle(tester);
    await tester.tap(find.text('Inizia').first);
    await settle(tester);

    await tapDone(tester);
    expect(find.text('Serie non salvata. Riprova.'), findsOneWidget);
    expect(find.text('1 · 30 kg × 10'), findsNothing);

    await tapDone(tester);
    expect(find.text('1 · 30 kg × 10'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the progress chart puts a 09:00 session on its own calendar '
      'day', (tester) async {
    await tester.runAsync(() async {
      await finishGiorno1At(DateTime(2026, 9, 21, 19), [(30, 10)]);
      await finishGiorno1At(DateTime(2026, 9, 28, 9), [(32.5, 10)]);
    });
    await tester.pumpWidget(buildApp());
    await settle(tester);

    await tester.tap(find.text('Progressi'));
    await settle(tester);
    await tester.tap(find.text('Chest press'));
    await settle(tester);

    expect(find.text('28/09'), findsWidgets);
    await unmount(tester);
  });

  testWidgets('Modifica data offers no day after today', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);
    await finishFromMenu(tester);

    await tester.tap(find.byTooltip('Modifica data'));
    await settle(tester);

    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.lastDate, DateUtils.dateOnly(DateTime.now()));
    await unmount(tester);
  });

  testWidgets('finishing a workout without sets goes home and says it is not '
      'saved', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);

    await finishFromMenu(tester);

    expect(find.text('Allenamento senza serie: non salvato'), findsOneWidget);
    expect(find.byType(SessionDetailScreen), findsNothing);
    expect(find.text('Allenamento in corso'), findsNothing);
    await unmount(tester);
  });

  testWidgets('the expanded list row shows the sets of the last time', (
    tester,
  ) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 9, 28, 10), [(30, 10), (32.5, 8)]),
    );

    await startGiorno1(tester, WorkoutLayout.list);
    expect(
      find.text('Ultima volta (lun 28 set): 30×10 · 32,5×8'),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('the focus card shows the sets of the last time and the grid '
      'does not', (tester) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 9, 28, 10), [(30, 10), (32.5, 8)]),
    );
    await startGiorno1(tester, WorkoutLayout.cards);
    final lastTime = find.text('Ultima volta (lun 28 set): 30×10 · 32,5×8');
    expect(lastTime, findsNothing);

    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    expect(lastTime, findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a home day card shows the date of the last time', (
    tester,
  ) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 9, 28, 10), [(30, 10)]),
    );

    await tester.pumpWidget(buildApp());
    await settle(tester);

    // Giorno 1 is done, so it sits under the next-day card, below the fold.
    final subtitle = find.text('9 esercizi · ultima: lun 28 set');
    await tester.scrollUntilVisible(subtitle, 100);
    expect(subtitle, findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the home marks the day after the last one done as next', (
    tester,
  ) async {
    await tester.runAsync(
      () => finishGiorno1At(DateTime(2026, 9, 28, 10), [(30, 10)]),
    );

    await tester.pumpWidget(buildApp());
    await settle(tester);

    // The next day is the hero card under `Prossimo allenamento`: its title
    // is the bare day name, while the other days show `name — focus`.
    expect(find.text('Prossimo allenamento'), findsOneWidget);
    final giorno2 = find.text('Giorno 2');
    expect(giorno2, findsOneWidget);
    final giorno1 = find.textContaining('Giorno 1');
    await tester.scrollUntilVisible(giorno1, 100);
    expect(
      tester.getTopLeft(giorno2).dy,
      lessThan(tester.getTopLeft(giorno1).dy),
    );
    await unmount(tester);
  });

  testWidgets('with every exercise complete the grid ends with Termina '
      'allenamento, which opens the workout detail', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await whileAppRuns(tester, completeOpenWorkout);

    await tester.scrollUntilVisible(
      finishButton(),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SessionExerciseGrid),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(finishButton());
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);

    expect(find.byType(SessionDetailScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('with every exercise complete the list ends with Termina '
      'allenamento', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    expect(finishButton(), findsNothing);

    await whileAppRuns(tester, completeOpenWorkout);
    await tester.scrollUntilVisible(
      finishButton(),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    expect(finishButton(), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('with every exercise complete the last focus card has Termina '
      'allenamento below the set panel', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await whileAppRuns(tester, completeOpenWorkout);
    await scrollToExercise(tester, lastExercise);

    await tester.tap(find.text(lastExercise));
    await settle(tester);

    expect(find.text('9/9'), findsOneWidget);
    expect(
      tester.getTopLeft(finishButton()).dy,
      greaterThan(tester.getBottomLeft(find.byType(SetPanel)).dy),
    );
    await unmount(tester);
  });

  testWidgets('a set that completes the focused exercise moves to the next '
      'one and the rest goes to the app bar', (tester) async {
    await startGiorno1(tester, WorkoutLayout.cards);
    await whileAppRuns(tester, () async {
      final chestPress = (await openWorkoutExercises()).first;
      await logSets(chestPress, 3);
    });
    await tester.tap(find.text('Chest press').first);
    await settle(tester);

    await tapDone(tester);

    expect(find.text('2/9'), findsOneWidget);
    expect(panelOf(ExerciseFocusPage, 'Shoulder press'), findsOneWidget);
    expect(inAppBar(find.byTooltip('Salta recupero')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on a logged set opens its actions', (tester) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);

    await tester.tap(find.text('1 · 30 kg × 10'));
    await settle(tester);

    expect(find.text('Modifica'), findsOneWidget);
    expect(find.text('Elimina'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a tap on a set row of the workout detail opens its actions', (
    tester,
  ) async {
    await startGiorno1(tester, WorkoutLayout.list);
    await tapDone(tester);
    await finishFromMenu(tester);

    await tester.tap(find.text('30 kg'));
    await settle(tester);

    expect(find.text('Modifica'), findsOneWidget);
    await unmount(tester);
  });

  group('Macchina occupata?', () {
    /// Taps `Inizia` in the card of [day] with the [layout] of the workout.
    Future<void> startDay(
      WidgetTester tester,
      String day,
      WorkoutLayout layout,
    ) async {
      await tester.runAsync(() => settings.setWorkoutLayout(layout));
      await tester.pumpWidget(buildApp());
      await settle(tester);
      final title = find.textContaining(day);
      await tester.scrollUntilVisible(title, 100);
      final card = find.ancestor(of: title, matching: find.byType(Card));
      await tester.tap(
        find.descendant(of: card, matching: find.text('Inizia')),
      );
      await settle(tester);
    }

    /// The seed has no catalog, so the test adds the first curated swap
    /// of Leg Press.
    Future<void> addHackSquat(WidgetTester tester) async {
      await tester.runAsync(
        () => db.customStatement(
          "INSERT INTO exercises (name, catalog_id, primary_muscle, equipment) "
          "VALUES ('Hack Squat', 'Hack_Squat', 'quadriceps', 'machine')",
        ),
      );
    }

    /// Opens the focus page of Leg Press in Giorno 3.
    Future<void> focusLegPress(WidgetTester tester) async {
      await addHackSquat(tester);
      await startDay(tester, 'Giorno 3', WorkoutLayout.cards);
      await tester.tap(find.text('Leg Press').first);
      await settle(tester);
    }

    Finder onFocusPage(String exercise, Finder finder) => find.descendant(
      of: find.widgetWithText(ExerciseFocusPage, exercise),
      matching: finder,
    );

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await settle(tester);
    }

    /// Opens the alternatives sheet and waits for drift to load its rows,
    /// which can take more than one [settle] on a busy machine.
    Future<void> openAlternatives(WidgetTester tester) async {
      await tapAndSettle(tester, find.byTooltip('Macchina occupata?'));
      for (
        var i = 0;
        i < 20 && find.text('Hack Squat').evaluate().isEmpty;
        i++
      ) {
        await settle(tester);
      }
    }

    testWidgets('the focus header offers the swap before the first set', (
      tester,
    ) async {
      await startGiorno1(tester, WorkoutLayout.cards);

      await tapAndSettle(tester, find.text('Chest press').first);

      expect(
        onFocusPage('Chest press', find.byTooltip('Macchina occupata?')),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets('the focus header hides the swap after the first set', (
      tester,
    ) async {
      await startGiorno1(tester, WorkoutLayout.cards);
      await tapAndSettle(tester, find.text('Chest press').first);

      await tapDone(tester);

      expect(
        onFocusPage('Chest press', find.byTooltip('Macchina occupata?')),
        findsNothing,
      );
      await unmount(tester);
    });

    testWidgets('the focus header hides the swap for a body only exercise', (
      tester,
    ) async {
      await startDay(tester, 'Giorno 2', WorkoutLayout.cards);
      await scrollToExercise(tester, 'Leg raises');

      await tapAndSettle(tester, find.text('Leg raises').first);

      expect(
        onFocusPage('Leg raises', find.byTooltip('Macchina occupata?')),
        findsNothing,
      );
      await unmount(tester);
    });

    testWidgets('a swap shows the substitute in place of Leg Press', (
      tester,
    ) async {
      await focusLegPress(tester);
      await openAlternatives(tester);

      await tapAndSettle(tester, find.text('Hack Squat'));

      expect(
        onFocusPage('Hack Squat', find.text('Al posto di Leg Press')),
        findsOneWidget,
      );
      expect(find.text('Sostituito con Hack Squat'), findsOneWidget);

      // The banner sits at the top and goes away on its own.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(find.text('Sostituito con Hack Squat'), findsNothing);
      await unmount(tester);
    });

    testWidgets('Annulla after a swap brings Leg Press back', (tester) async {
      await focusLegPress(tester);
      await openAlternatives(tester);
      await tapAndSettle(tester, find.text('Hack Squat'));

      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(MaterialBanner),
          matching: find.text('Annulla'),
        ),
      );

      expect(find.widgetWithText(ExerciseFocusPage, 'Leg Press'), findsOne);
      expect(find.text('Al posto di Leg Press'), findsNothing);
      await unmount(tester);
    });

    testWidgets('Fallo più tardi shows the next exercise', (tester) async {
      await focusLegPress(tester);
      await openAlternatives(tester);

      await tapAndSettle(tester, find.text('Fallo più tardi'));

      expect(find.widgetWithText(ExerciseFocusPage, 'Leg Extension'), findsOne);
      expect(find.text('Leg Press spostato in fondo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await unmount(tester);
    });

    testWidgets('a long press on a grid card offers the swap', (tester) async {
      await startGiorno1(tester, WorkoutLayout.cards);

      await tester.longPress(find.text('Chest press').first);
      await settle(tester);

      expect(find.text('Sostituisci esercizio'), findsOneWidget);
      await unmount(tester);
    });
  });
}
