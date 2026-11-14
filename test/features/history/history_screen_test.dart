import 'dart:io';

import 'package:clock/clock.dart';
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
import 'package:gym_way/features/history/consistency_card.dart';
import 'package:gym_way/features/history/history_screen.dart';
import 'package:gym_way/features/history/session_detail_screen.dart';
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

/// Saturday 14 November 2026 at noon, in the week of Monday 9 November.
final _today = Clock.fixed(DateTime(2026, 11, 14, 12));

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

  /// A finished session of one set that starts at [start].
  Future<void> addSession(DateTime start, {String dayLabel = 'Giorno 1'}) {
    return _insertSession(db, start, dayLabel);
  }

  /// Lets drift finish its real async work.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> show(WidgetTester tester) async {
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
          home: const HistoryScreen(),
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

  /// The month [title] at the top of the calendar card.
  Finder calendarTitle(String title) => find.descendant(
    of: find.byType(ConsistencyCard),
    matching: find.text(title),
  );

  /// The day number [day] inside a filled calendar circle.
  Finder filledDay(WidgetTester tester, String day) {
    final filled = Theme.of(tester.element(find.byType(HistoryScreen)))
        .colorScheme
        .primaryContainer;
    final circle = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).color == filled,
    );
    return find.descendant(of: circle, matching: find.text(day));
  }

  /// Two full weeks before the current one, and one session on Tuesday 10.
  Future<void> addTwoFullWeeks() async {
    for (final day in [26, 28, 30]) {
      await addSession(DateTime(2026, 10, day, 18));
    }
    for (final day in [2, 4, 6, 10]) {
      await addSession(DateTime(2026, 11, day, 18));
    }
  }

  testWidgets('November 2026 shows a filled 10 and two weeks in a row', (
    tester,
  ) {
    return withClock(_today, () async {
      await tester.runAsync(addTwoFullWeeks);

      await show(tester);

      expect(calendarTitle('Novembre 2026'), findsOneWidget);
      expect(filledDay(tester, '10'), findsOneWidget);
      expect(find.text('Settimane di fila: 2'), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('a day without sessions is not filled', (tester) {
    return withClock(_today, () async {
      await tester.runAsync(addTwoFullWeeks);

      await show(tester);

      expect(filledDay(tester, '11'), findsNothing);
      await unmount(tester);
    });
  });

  testWidgets('the current week shows its sessions of the target', (tester) {
    return withClock(_today, () async {
      await tester.runAsync(addTwoFullWeeks);

      await show(tester);

      expect(find.text('Questa settimana: 1 di 3'), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('a screen reader reads the weekday, date and sessions', (tester) {
    return withClock(_today, () async {
      await tester.runAsync(addTwoFullWeeks);

      await show(tester);

      expect(
        find.bySemanticsLabel('Martedì 10 novembre: 1 allenamento'),
        findsOneWidget,
      );
      await unmount(tester);
    });
  });

  testWidgets('the next month arrow is off on the current month', (tester) {
    return withClock(_today, () async {
      await show(tester);

      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );

      expect(next.onPressed, isNull);
      await unmount(tester);
    });
  });

  testWidgets('the previous month arrow shows October 2026', (tester) {
    return withClock(_today, () async {
      await show(tester);

      await tester.tap(find.byTooltip('Mese precedente'));
      await settle(tester);

      expect(calendarTitle('Ottobre 2026'), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('a day with one session opens the session', (tester) {
    return withClock(_today, () async {
      await tester.runAsync(addTwoFullWeeks);
      await show(tester);

      await tester.tap(
        find.bySemanticsLabel('Martedì 10 novembre: 1 allenamento'),
      );
      await settle(tester);

      expect(find.byType(SessionDetailScreen), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('a day with two sessions scrolls the list to them', (tester) {
    return withClock(_today, () async {
      await tester.runAsync(() async {
        await addSession(DateTime(2026, 10, 5, 7), dayLabel: 'Mattina');
        await addSession(DateTime(2026, 10, 5, 18), dayLabel: 'Sera');
        await addTwoFullWeeks();
        for (final day in [7, 9, 12, 14, 16, 19, 21, 23]) {
          await addSession(DateTime(2026, 10, day, 18));
        }
      });
      await show(tester);
      await tester.tap(find.byTooltip('Mese precedente'));
      await settle(tester);
      expect(find.text('Sera').hitTestable(), findsNothing);

      await tester.tap(
        find.bySemanticsLabel('Lunedì 5 ottobre: 2 allenamenti'),
      );
      await settle(tester);

      expect(find.text('Sera').hitTestable(), findsOneWidget);
      expect(find.byType(SessionDetailScreen), findsNothing);
      await unmount(tester);
    });
  });
}

/// Inserts a finished session that starts at [start], with one set of
/// 40 kg × 10 of an exercise of its own.
Future<void> _insertSession(
  AppDatabase db,
  DateTime start,
  String dayLabel,
) async {
  final exercise = await db
      .into(db.exercises)
      .insertReturning(ExercisesCompanion.insert(name: 'Panca $start'));
  final sessionId = await db
      .into(db.workoutSessions)
      .insert(
        WorkoutSessionsCompanion.insert(
          planName: 'Scheda',
          dayLabel: dayLabel,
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
  await db
      .into(db.setLogs)
      .insert(
        SetLogsCompanion.insert(
          sessionExerciseId: sessionExerciseId,
          setNumber: 1,
          reps: const Value(10),
          weightKg: const Value(40),
          completedAt: start.add(const Duration(minutes: 3)),
        ),
      );
}
