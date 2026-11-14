import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app_scope.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/auto_backup.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/features/settings/device_jobs.dart';
import 'package:gym_way/features/settings/settings_screen.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/features/workout/workout_reminders.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../data/memory_backup_store.dart';
import 'workout/recording_reminder_scheduler.dart';
import 'workout/recording_rest_alarm.dart';

const _changelog = '''
# Changelog

Intro text about the format.

## [0.9.0] - 2026-10-04

### Added

- Nuova funzione nove.
''';

/// Serves [_changelog] as `CHANGELOG.md`.
class _ChangelogBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'CHANGELOG.md') return rootBundle.load(key);
    return ByteData.sublistView(utf8.encode(_changelog));
  }
}

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

void main() {
  late AppDatabase db;
  late AppSettings settings;
  late MemoryBackupStore store;
  late RecordingReminderScheduler scheduler;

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
    store = MemoryBackupStore();
    scheduler = RecordingReminderScheduler();
  });

  tearDown(() => db.close());

  Widget buildSettings() {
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
      child: DeviceJobs(
        autoBackup: AutoBackup(
          settings: settings,
          exportJson: () async => '{}',
          store: store,
          now: () => DateTime(2026, 11, 14, 18, 30),
        ),
        reminders: WorkoutReminders(
          settings: settings,
          scheduler: scheduler,
          nextDay: () async => null,
        ),
        child: DefaultAssetBundle(
          bundle: _ChangelogBundle(),
          child: const MaterialApp(
            locale: Locale('it'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: SettingsScreen(),
          ),
        ),
      ),
    );
  }

  testWidgets('the settings screen shows the app version and build number', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'gym-way',
      packageName: 'dev.waydotnet.gym_way',
      version: '0.6.0',
      buildNumber: '42',
      buildSignature: '',
    );

    await tester.pumpWidget(buildSettings());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byIcon(Icons.info_outline), 100);

    expect(find.text('Versione 0.6.0 (build 42)'), findsOneWidget);
  });

  testWidgets('Novità opens the release notes without the intro', (
    tester,
  ) async {
    await tester.pumpWidget(buildSettings());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Novità'), 100);

    await tester.tap(find.text('Novità'));
    await tester.pumpAndSettle();

    expect(find.text('[0.9.0] - 2026-10-04'), findsOneWidget);
    expect(find.text('Intro text about the format.'), findsNothing);
  });

  testWidgets('Incremento peso stores the chosen weight step', (tester) async {
    await tester.pumpWidget(buildSettings());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('5'), 100);
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect(settings.weightStep.value, 5.0);
  });

  Future<void> showRow(WidgetTester tester, String text) async {
    await tester.pumpWidget(buildSettings());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(text), 100);
    await tester.pumpAndSettle();
  }

  bool chipSelected(WidgetTester tester, String label) => tester
      .widget<FilterChip>(find.widgetWithText(FilterChip, label))
      .selected;

  testWidgets('Promemoria shows Monday, Wednesday and Friday at 18:00', (
    tester,
  ) async {
    await showRow(tester, 'Ora');

    expect(find.text('Promemoria allenamento'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(chipSelected(tester, 'lun'), isTrue);
    expect(chipSelected(tester, 'mar'), isFalse);
    expect(chipSelected(tester, 'ven'), isTrue);
  });

  testWidgets('turning on the reminders asks the permission and stores them', (
    tester,
  ) async {
    await showRow(tester, 'Promemoria allenamento');

    await tester.tap(find.text('Promemoria allenamento'));
    await tester.pumpAndSettle();
    final reloaded = await AppSettings.load(SharedPreferencesAsync());

    expect(scheduler.permissionRequests, 1);
    expect(reloaded.reminders.value, isTrue);
    expect(scheduler.scheduled.keys, [101, 103, 105]);
  });

  testWidgets('a refused notification permission keeps the reminders off', (
    tester,
  ) async {
    scheduler = RecordingReminderScheduler(permitted: false);
    await showRow(tester, 'Promemoria allenamento');

    await tester.tap(find.text('Promemoria allenamento'));
    await tester.pumpAndSettle();

    expect(settings.reminders.value, isFalse);
    expect(
      find.text('Consenti le notifiche di GymWay per ricevere i promemoria.'),
      findsOneWidget,
    );
  });

  testWidgets('a tapped day chip stores the day', (tester) async {
    await showRow(tester, 'Ora');

    await tester.tap(find.widgetWithText(FilterChip, 'mar'));
    await tester.pumpAndSettle();
    final reloaded = await AppSettings.load(SharedPreferencesAsync());

    expect(reloaded.reminderDays.value, {1, 2, 3, 5});
  });

  testWidgets('turning on Backup automatico stores it and writes a backup', (
    tester,
  ) async {
    await showRow(tester, 'Fai backup ora');
    expect(find.text('Ultimo backup: mai'), findsOneWidget);

    await tester.tap(find.text('Backup automatico'));
    await tester.pumpAndSettle();
    final reloaded = await AppSettings.load(SharedPreferencesAsync());

    expect(reloaded.autoBackup.value, isTrue);
    expect(store.files.keys, ['gym-way-backup-20261114-183000.json']);
    expect(find.text('Ultimo backup: 14/11/2026 18:30'), findsOneWidget);
  });

  testWidgets('Fai backup ora writes a backup and names the folder', (
    tester,
  ) async {
    await showRow(tester, 'Fai backup ora');

    await tester.tap(find.text('Fai backup ora'));
    await tester.pumpAndSettle();

    expect(store.files.keys, ['gym-way-backup-20261114-183000.json']);
    expect(find.text('Backup salvato in Download/GymWay'), findsOneWidget);
  });
}
