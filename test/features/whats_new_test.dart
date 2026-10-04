import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app_scope.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/features/settings/whats_new.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'workout/recording_rest_alarm.dart';

const _changelog = '''
# Changelog

Intro text about the format.

## [0.9.0] - 2026-10-04

### Added

- Nuova funzione nove.

## [0.8.0] - 2026-10-03

### Fixed

- Correzione otto.

## [0.7.0] - 2026-10-02

### Changed

- Modifica sette.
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
  group('changelogSection', () {
    test('returns the notes of the first version', () {
      expect(
        changelogSection(_changelog, '0.9.0'),
        '### Added\n\n- Nuova funzione nove.',
      );
    });

    test('returns the notes of a middle version', () {
      expect(
        changelogSection(_changelog, '0.8.0'),
        '### Fixed\n\n- Correzione otto.',
      );
    });

    test('returns the notes of the last version', () {
      expect(
        changelogSection(_changelog, '0.7.0'),
        '### Changed\n\n- Modifica sette.',
      );
    });

    test('returns null for a version that is not in the changelog', () {
      expect(changelogSection(_changelog, '1.0.0'), isNull);
    });

    test('a version prefix does not match a longer version', () {
      expect(changelogSection(_changelog, '0.9'), isNull);
    });
  });

  test('changelogReleases drops the intro above the first release', () {
    final releases = changelogReleases(_changelog);

    expect(releases.startsWith('## [0.9.0] - 2026-10-04\n'), isTrue);
  });

  group('showWhatsNewIfUpdated', () {
    late AppDatabase db;
    late AppSettings settings;

    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      settings = await AppSettings.load(SharedPreferencesAsync());
      PackageInfo.setMockInitialValues(
        appName: 'gym-way',
        packageName: 'dev.waydotnet.gym_way',
        version: '0.9.0',
        buildNumber: '1',
        buildSignature: '',
      );
    });

    tearDown(() => db.close());

    Widget buildApp({required bool freshInstall}) {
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
        child: DefaultAssetBundle(
          bundle: _ChangelogBundle(),
          child: MaterialApp(
            locale: const Locale('it'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showWhatsNewIfUpdated(
                      context,
                      freshInstall: freshInstall,
                    ),
                    child: const Text('Controlla'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Future<void> runCheck(
      WidgetTester tester, {
      bool freshInstall = false,
    }) async {
      await tester.pumpWidget(buildApp(freshInstall: freshInstall));
      await tester.tap(find.text('Controlla'));
      await tester.pumpAndSettle();
    }

    testWidgets('a fresh install shows no sheet', (tester) async {
      await runCheck(tester, freshInstall: true);

      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('a fresh install stores the installed version', (tester) async {
      await runCheck(tester, freshInstall: true);

      expect(settings.lastSeenVersion, '0.9.0');
    });

    testWidgets('an update without a stored version shows the new notes', (
      tester,
    ) async {
      await runCheck(tester);

      expect(find.text('Novità della versione 0.9.0'), findsOneWidget);
      expect(find.text('Nuova funzione nove.'), findsOneWidget);
    });

    testWidgets(
      'closing the sheet of an update without a stored version stores it',
      (tester) async {
        await runCheck(tester);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(settings.lastSeenVersion, '0.9.0');
      },
    );

    testWidgets('after an update the sheet shows only the new notes', (
      tester,
    ) async {
      await settings.setLastSeenVersion('0.8.0');

      await runCheck(tester);

      expect(find.text('Novità della versione 0.9.0'), findsOneWidget);
      expect(find.text('Nuova funzione nove.'), findsOneWidget);
      expect(find.text('Correzione otto.'), findsNothing);
    });

    testWidgets('closing the update sheet stores the installed version', (
      tester,
    ) async {
      await settings.setLastSeenVersion('0.8.0');
      await runCheck(tester);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(settings.lastSeenVersion, '0.9.0');
    });

    testWidgets('the same version shows no sheet', (tester) async {
      await settings.setLastSeenVersion('0.9.0');

      await runCheck(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(settings.lastSeenVersion, '0.9.0');
    });
  });
}
