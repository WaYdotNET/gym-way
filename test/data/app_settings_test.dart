import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  test('the text scale is normal when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
  });

  test('a chosen text scale is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setTextScale(1.2);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.2);
    expect(reloaded.textScale.value, 1.2);
  });

  test('an unknown stored text scale loads as normal', () async {
    await prefs.setDouble('textScale', 3.0);

    final settings = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
  });

  test('setting an unknown text scale stores the normal size', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setTextScale(2.0);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
    expect(reloaded.textScale.value, 1.0);
  });

  test('the last seen version is null when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.lastSeenVersion, isNull);
  });

  test('a stored last seen version is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setLastSeenVersion('0.9.0');
    final reloaded = await AppSettings.load(prefs);

    expect(settings.lastSeenVersion, '0.9.0');
    expect(reloaded.lastSeenVersion, '0.9.0');
  });

  test('the muscle maps show the male body when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.bodyFigure.value, BodyFigure.male);
  });

  test('a chosen body figure is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setBodyFigure(BodyFigure.female);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.bodyFigure.value, BodyFigure.female);
    expect(reloaded.bodyFigure.value, BodyFigure.female);
  });

  test('the weight step is 2.5 kg when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
  });

  test('a chosen weight step is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setWeightStep(1.25);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 1.25);
    expect(reloaded.weightStep.value, 1.25);
  });

  test('setting an unknown weight step stores 2.5 kg', () async {
    final settings = await AppSettings.load(prefs);
    await settings.setWeightStep(5);

    await settings.setWeightStep(3);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
    expect(reloaded.weightStep.value, 2.5);
  });

  test('an unknown stored weight step loads as 2.5 kg', () async {
    await prefs.setDouble('weightStep', 7.5);

    final settings = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
  });

  test('the automatic backup is off when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.autoBackup.value, isFalse);
    expect(settings.lastBackupAt.value, isNull);
  });

  test('a turned on automatic backup is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setAutoBackup(true);
    final reloaded = await AppSettings.load(prefs);

    expect(reloaded.autoBackup.value, isTrue);
  });

  test('the last backup time is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setLastBackupAt(DateTime(2026, 11, 14, 18, 30));
    final reloaded = await AppSettings.load(prefs);

    expect(reloaded.lastBackupAt.value, DateTime(2026, 11, 14, 18, 30));
  });

  test('the reminders are off on Monday, Wednesday and Friday at 18:00 '
      'when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.reminders.value, isFalse);
    expect(settings.reminderDays.value, {1, 3, 5});
    expect(settings.reminderTime.value, const TimeOfDay(hour: 18, minute: 0));
  });

  test('turned on reminders are kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setReminders(true);
    final reloaded = await AppSettings.load(prefs);

    expect(reloaded.reminders.value, isTrue);
  });

  test('chosen reminder days are kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setReminderDays({2, 4, 6, 7});
    final reloaded = await AppSettings.load(prefs);

    expect(reloaded.reminderDays.value, {2, 4, 6, 7});
  });

  test('a reminder day outside Monday to Sunday is dropped', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setReminderDays({0, 2, 8});
    final reloaded = await AppSettings.load(prefs);

    expect(settings.reminderDays.value, {2});
    expect(reloaded.reminderDays.value, {2});
  });

  test('a chosen reminder time is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setReminderTime(const TimeOfDay(hour: 7, minute: 45));
    final reloaded = await AppSettings.load(prefs);

    expect(reloaded.reminderTime.value, const TimeOfDay(hour: 7, minute: 45));
  });
}
