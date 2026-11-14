import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/auto_backup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'memory_backup_store.dart';

void main() {
  final now = DateTime(2026, 11, 14, 18, 30, 5);
  late AppSettings settings;
  late MemoryBackupStore store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
    store = MemoryBackupStore();
  });

  AutoBackup autoBackup() => AutoBackup(
    settings: settings,
    exportJson: () async => '{"format":"gym-way-backup"}',
    store: store,
    now: () => now,
  );

  group('isBackupDue', () {
    test('a backup is due when none was written', () {
      expect(isBackupDue(null, now), isTrue);
    });

    test('a backup of 6 days and 23 hours ago is not due', () {
      final last = now.subtract(const Duration(days: 6, hours: 23));

      expect(isBackupDue(last, now), isFalse);
    });

    test('a backup of exactly 7 days ago is due', () {
      final last = now.subtract(const Duration(days: 7));

      expect(isBackupDue(last, now), isTrue);
    });
  });

  test('the file name holds the date and time to the second', () {
    expect(backupFileName(now), 'gym-way-backup-20261114-183005.json');
  });

  group('staleBackups', () {
    test('five backups or fewer stay', () {
      final names = [
        'gym-way-backup-20261001-100000.json',
        'gym-way-backup-20261008-100000.json',
        'gym-way-backup-20261015-100000.json',
        'gym-way-backup-20261022-100000.json',
        'gym-way-backup-20261029-100000.json',
      ];

      expect(staleBackups(names), isEmpty);
    });

    test('the oldest backups beyond the five newest go', () {
      final names = [
        'gym-way-backup-20261029-100000.json',
        'gym-way-backup-20261001-100000.json',
        'gym-way-backup-20261105-100000.json',
        'gym-way-backup-20261015-100000.json',
        'gym-way-backup-20261008-100000.json',
        'gym-way-backup-20261022-100000.json',
        'gym-way-backup-20260924-100000.json',
      ];

      expect(staleBackups(names), [
        'gym-way-backup-20260924-100000.json',
        'gym-way-backup-20261001-100000.json',
      ]);
    });

    test('a file with another name never goes', () {
      final names = [
        'notes.txt',
        'gym-way-backup-20260101-0000.json',
        for (var day = 10; day <= 15; day++)
          'gym-way-backup-202611$day-100000.json',
      ];

      expect(staleBackups(names), ['gym-way-backup-20261110-100000.json']);
    });
  });

  group('AutoBackup.runIfDue', () {
    test('writes nothing while the automatic backup is off', () async {
      final wrote = await autoBackup().runIfDue();

      expect(wrote, isFalse);
      expect(store.files, isEmpty);
    });

    test(
      'writes the export and records the time when a backup is due',
      () async {
        await settings.setAutoBackup(true);

        final wrote = await autoBackup().runIfDue();

        expect(wrote, isTrue);
        expect(store.files, {
          'gym-way-backup-20261114-183005.json': '{"format":"gym-way-backup"}',
        });
        expect(settings.lastBackupAt.value, now);
      },
    );

    test('writes nothing when the last backup is 3 days old', () async {
      await settings.setAutoBackup(true);
      await settings.setLastBackupAt(now.subtract(const Duration(days: 3)));

      final wrote = await autoBackup().runIfDue();

      expect(wrote, isFalse);
      expect(store.files, isEmpty);
    });

    test('a new backup deletes the oldest of five files', () async {
      await settings.setAutoBackup(true);
      store = MemoryBackupStore({
        for (var day = 10; day <= 14; day++)
          'gym-way-backup-202610$day-100000.json': '{}',
      });

      await autoBackup().runIfDue();

      expect(store.files.keys.toSet(), {
        'gym-way-backup-20261011-100000.json',
        'gym-way-backup-20261012-100000.json',
        'gym-way-backup-20261013-100000.json',
        'gym-way-backup-20261014-100000.json',
        'gym-way-backup-20261114-183005.json',
      });
    });
  });

  test('a failed backup leaves the last backup time unchanged', () async {
    await settings.setAutoBackup(true);
    final failing = AutoBackup(
      settings: settings,
      exportJson: () async => throw const FileSystemException('full'),
      store: store,
      now: () => now,
    );

    await expectLater(failing.runIfDue(), throwsA(isA<FileSystemException>()));

    expect(settings.lastBackupAt.value, isNull);
  });

  group('DirectoryBackupStore', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('backups'));
    tearDown(() => root.deleteSync(recursive: true));

    test('writes into a missing folder, lists and deletes the file', () async {
      final folder = Directory('${root.path}/Download/GymWay');
      final directoryStore = DirectoryBackupStore(() async => folder);

      await directoryStore.write('a.json', '{}');
      final afterWrite = await directoryStore.list();
      await directoryStore.delete('a.json');

      expect(afterWrite, ['a.json']);
      expect(await directoryStore.list(), isEmpty);
    });

    test('a missing folder lists no file', () async {
      final folder = Directory('${root.path}/missing');

      expect(await DirectoryBackupStore(() async => folder).list(), isEmpty);
    });
  });
}
