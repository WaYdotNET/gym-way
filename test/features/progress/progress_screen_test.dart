import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app_scope.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/domain/stats.dart';
import 'package:gym_way/features/progress/exercise_progress_screen.dart';
import 'package:gym_way/features/progress/progress_screen.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../workout/recording_rest_alarm.dart';

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

typedef _Lift = ({double weightKg, int reps});

void main() {
  late AppDatabase db;
  late AppSettings settings;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('it_IT');
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  Future<Exercise> addExercise(String name, String primary, String secondary) {
    return db
        .into(db.exercises)
        .insertReturning(
          ExercisesCompanion.insert(
            name: name,
            primaryMuscle: Value(primary),
            secondaryMuscles: Value(secondary),
          ),
        );
  }

  /// A finished session that starts at [start] with [lifts] of [exercise].
  Future<void> addSession(
    DateTime start,
    Exercise exercise,
    List<_Lift> lifts,
  ) async {
    final sessionId = await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            planName: 'Scheda',
            dayLabel: 'Giorno 1',
            startedAt: start,
            finishedAt: Value(start.add(const Duration(hours: 1))),
          ),
        );
    final sessionExerciseId = await db
        .into(db.sessionExercises)
        .insert(
          SessionExercisesCompanion.insert(
            sessionId: sessionId,
            exerciseId: exercise.id,
            position: 0,
          ),
        );
    for (final (index, lift) in lifts.indexed) {
      await db
          .into(db.setLogs)
          .insert(
            SetLogsCompanion.insert(
              sessionExerciseId: sessionExerciseId,
              setNumber: index + 1,
              reps: Value(lift.reps),
              weightKg: Value(lift.weightKg),
              completedAt: start.add(Duration(minutes: index * 3)),
            ),
          );
    }
  }

  /// Lets drift finish its real async work.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> show(WidgetTester tester, Widget home) async {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    await tester.pumpWidget(
      AppScope(
        db: db,
        plans: PlanRepository(db),
        sessions: SessionRepository(db),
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
          home: home,
        ),
      ),
    );
    await settle(tester);
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  /// Monday 01:00 of the current week, so the session is in the current
  /// week on any day that the test runs.
  DateTime thisWeek() =>
      weekStartOf(DateTime.now()).add(const Duration(hours: 1));

  const lift40x10 = (weightKg: 40.0, reps: 10);

  /// What a screen reader says for the weekly card: its texts, one per line.
  String weeklyCardLabel(WidgetTester tester) =>
      tester.getSemantics(find.text('Volume settimanale')).label;

  testWidgets('the week legend lists each group with its sets, most first', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final bench = await addExercise('Panca', 'chest', 'triceps,shoulders');
      final pushdown = await addExercise('Pushdown', 'triceps', '');
      await addSession(thisWeek(), bench, [lift40x10, lift40x10, lift40x10]);
      await addSession(thisWeek(), pushdown, [lift40x10, lift40x10]);
    });

    await show(tester, const ProgressScreen());

    expect(
      weeklyCardLabel(tester),
      contains('Tricipiti: 3,5 serie\nPetto: 3 serie\nSpalle: 1,5 serie'),
    );
    await unmount(tester);
  });

  testWidgets('a week without sets says so', (tester) async {
    await show(tester, const ProgressScreen());

    expect(
      find.text('Nessuna serie registrata in questa settimana.'),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('the previous week button opens last week', (tester) async {
    await tester.runAsync(() async {
      final bench = await addExercise('Panca', 'chest', '');
      final lastWeek = previousWeekStart(weekStartOf(DateTime.now()));
      await addSession(lastWeek.add(const Duration(hours: 18)), bench, [
        lift40x10,
      ]);
    });
    await show(tester, const ProgressScreen());

    await tester.tap(find.byTooltip('Settimana precedente'));
    await settle(tester);

    expect(weeklyCardLabel(tester), contains('Petto: 1 serie'));
    await unmount(tester);
  });

  testWidgets('the records card shows the 1RM rounded to 0.5 kg', (
    tester,
  ) async {
    late Exercise bench;
    await tester.runAsync(() async {
      bench = await addExercise('Panca', 'chest', '');
      await addSession(DateTime(2026, 10, 1, 18), bench, [
        (weightKg: 60, reps: 12),
        (weightKg: 100, reps: 5),
      ]);
    });

    await show(tester, ExerciseProgressScreen(exercise: bench));

    expect(find.text('Massimale stimato (1RM)'), findsOneWidget);
    expect(find.text('116,5 kg'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a period without sessions explains why the list is empty', (
    tester,
  ) async {
    late Exercise bench;
    await tester.runAsync(() async {
      bench = await addExercise('Panca', 'chest', '');
      final twoYearsAgo = DateTime.now().subtract(const Duration(days: 730));
      await addSession(twoYearsAgo, bench, [lift40x10]);
    });
    await show(tester, ExerciseProgressScreen(exercise: bench));

    await tester.tap(find.text('1 anno'));
    await settle(tester);

    expect(
      find.text(
        'Nessuna sessione in questo periodo. Scegli un periodo più lungo.',
      ),
      findsOneWidget,
    );
    await unmount(tester);
  });
}
