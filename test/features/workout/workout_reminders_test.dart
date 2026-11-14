import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/seed.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/features/workout/workout_reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:timezone/timezone.dart' as tz;

import 'recording_reminder_scheduler.dart';

const _day2 = PlanDay(
  id: 2,
  planId: 1,
  position: 1,
  name: 'Giorno 2',
  focus: 'Schiena, Bicipiti, Addominali',
);

void main() {
  late AppSettings settings;
  late RecordingReminderScheduler scheduler;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
    scheduler = RecordingReminderScheduler();
  });

  WorkoutReminders reminders({PlanDay? next = _day2}) => WorkoutReminders(
    settings: settings,
    scheduler: scheduler,
    nextDay: () async => next,
  );

  test('the reminders of Friday and Monday at 7:30 come in weekday order', () {
    final list = weeklyReminders({5, 1}, const TimeOfDay(hour: 7, minute: 30));

    expect(list, [
      (id: 101, weekday: 1, hour: 7, minute: 30),
      (id: 105, weekday: 5, hour: 7, minute: 30),
    ]);
  });

  test('the body names the next day with its focus', () async {
    await settings.setReminders(true);

    await reminders().reschedule();

    expect(scheduler.scheduled.values.first.text, (
      channel: 'Promemoria allenamento',
      title: 'È ora di allenarti',
      body: 'Oggi: Giorno 2 — Schiena, Bicipiti, Addominali',
    ));
  });

  test('the body names only the day when it has no focus', () async {
    await settings.setReminders(true);
    final day = _day2.copyWith(focus: '');

    await reminders(next: day).reschedule();

    expect(scheduler.scheduled.values.first.text.body, 'Oggi: Giorno 2');
  });

  test('without an active plan the body asks to choose a plan', () async {
    await settings.setReminders(true);

    await reminders(next: null).reschedule();

    expect(
      scheduler.scheduled.values.first.text.body,
      "Scegli una scheda e inizia l'allenamento.",
    );
  });

  test('turned on reminders show on Monday, Wednesday and Friday at 18:00 '
      'by default', () async {
    await settings.setReminders(true);

    await reminders().reschedule();

    expect(scheduler.scheduled.values.map((s) => s.reminder), [
      (id: 101, weekday: 1, hour: 18, minute: 0),
      (id: 103, weekday: 3, hour: 18, minute: 0),
      (id: 105, weekday: 5, hour: 18, minute: 0),
    ]);
  });

  test('a removed day loses its reminder at the next reschedule', () async {
    await settings.setReminders(true);
    final workoutReminders = reminders();
    await workoutReminders.reschedule();

    await settings.setReminderDays({1, 5});
    await workoutReminders.reschedule();

    expect(scheduler.scheduled.keys, [101, 105]);
  });

  test('turned off reminders remove every scheduled reminder', () async {
    await settings.setReminders(true);
    final workoutReminders = reminders();
    await workoutReminders.reschedule();

    await settings.setReminders(false);
    await workoutReminders.reschedule();

    expect(scheduler.scheduled, isEmpty);
  });

  group('nextWeeklyInstance', () {
    // Wednesday 11 November 2026, 19:00.
    final now = tz.TZDateTime(tz.UTC, 2026, 11, 11, 19);

    test('a later weekday comes in the same week', () {
      const friday = (id: 105, weekday: 5, hour: 18, minute: 0);

      expect(
        nextWeeklyInstance(now, friday),
        tz.TZDateTime(tz.UTC, 2026, 11, 13, 18),
      );
    });

    test('today at a later time comes today', () {
      const wednesday = (id: 103, weekday: 3, hour: 20, minute: 15);

      expect(
        nextWeeklyInstance(now, wednesday),
        tz.TZDateTime(tz.UTC, 2026, 11, 11, 20, 15),
      );
    });

    test('today at a past time comes next week', () {
      const wednesday = (id: 103, weekday: 3, hour: 18, minute: 0);

      expect(
        nextWeeklyInstance(now, wednesday),
        tz.TZDateTime(tz.UTC, 2026, 11, 18, 18),
      );
    });

    test('an earlier weekday comes next week', () {
      const monday = (id: 101, weekday: 1, hour: 18, minute: 0);

      expect(
        nextWeeklyInstance(now, monday),
        tz.TZDateTime(tz.UTC, 2026, 11, 16, 18),
      );
    });
  });

  test('the next planned day of a new seed plan is its first day', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await insertSeedPlan(db);
    final plans = PlanRepository(db);

    final next = await nextPlannedDay(plans, SessionRepository(db));

    expect(reminderDayLabel(next!), 'Giorno 1 — Petto, Spalle, Tricipiti');
  });
}
