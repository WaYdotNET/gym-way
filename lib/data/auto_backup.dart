import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'app_settings.dart';

/// The folder of the backups, below the root of the shared storage.
const backupFolder = 'Download/GymWay';

/// The age of the last backup that makes the next one due.
const backupInterval = Duration(days: 7);

/// The number of backup files that stay in [backupFolder].
const keptBackups = 5;

/// The names that [backupFileName] makes. Other files in the folder are
/// never deleted.
final _backupName = RegExp(r'^gym-way-backup-\d{8}-\d{6}\.json$');

/// The folder that keeps the backup files. Tests pass a fake.
abstract interface class BackupStore {
  /// The names of the files in the folder.
  Future<List<String>> list();

  /// Writes [contents] to a new file [name].
  Future<void> write(String name, String contents);

  Future<void> delete(String name);
}

/// A [BackupStore] on a directory of the file system.
class DirectoryBackupStore implements BackupStore {
  /// [locate] finds the directory at each call, so a missing storage fails
  /// the backup and not the app start.
  DirectoryBackupStore(this.locate);

  final Future<Directory> Function() locate;

  @override
  Future<List<String>> list() async {
    final directory = await locate();
    if (!await directory.exists()) return const [];
    final files = directory.list().where((entry) => entry is File);
    return files.map((file) => file.uri.pathSegments.last).toList();
  }

  @override
  Future<void> write(String name, String contents) async {
    final directory = await locate();
    await directory.create(recursive: true);
    await File('${directory.path}/$name').writeAsString(contents, flush: true);
  }

  @override
  Future<void> delete(String name) async {
    final directory = await locate();
    await File('${directory.path}/$name').delete();
  }
}

/// The [backupFolder] in the shared storage, for example
/// `/storage/emulated/0/Download/GymWay`.
///
/// Android deletes the app-specific folders at uninstall, so the backups go
/// to the shared `Download` folder. From Android 11, an app writes there
/// with the `File` API and without a permission. The root comes from the
/// app-specific external folder, `<root>/Android/data/<package>/files`,
/// because a second user or a work profile has a different root.
Future<Directory> sharedBackupDirectory() async {
  final appFolder = await getExternalStorageDirectory();
  if (appFolder == null) {
    throw const FileSystemException('Memoria condivisa non disponibile');
  }
  final root = appFolder.path.split('/Android/').first;
  return Directory('$root/$backupFolder');
}

/// True when no backup exists yet, or when the last one is [backupInterval]
/// old or older.
bool isBackupDue(DateTime? last, DateTime now) =>
    last == null || !now.isBefore(last.add(backupInterval));

/// `gym-way-backup-20261114-153012.json` for 14 November 2026, 15:30:12.
/// The name sorts in time order.
String backupFileName(DateTime at) =>
    'gym-way-backup-${DateFormat('yyyyMMdd-HHmmss').format(at)}.json';

/// The backup files to delete, so that only the [keptBackups] newest stay.
List<String> staleBackups(Iterable<String> names) {
  final backups = names.where(_backupName.hasMatch).toList()..sort();
  final extra = backups.length - keptBackups;
  return extra > 0 ? backups.sublist(0, extra) : const [];
}

/// Writes the JSON backup of the manual export to [store] once a week, and
/// keeps the [keptBackups] newest files.
class AutoBackup {
  AutoBackup({
    required this.settings,
    required this.exportJson,
    required this.store,
    this.now = DateTime.now,
  });

  final AppSettings settings;
  final Future<String> Function() exportJson;
  final BackupStore store;
  final DateTime Function() now;
  Future<void>? _running;

  /// Writes a backup when the automatic backup is on and the last backup is
  /// due. Returns true when it wrote one. Throws when the write fails.
  Future<bool> runIfDue() async {
    if (!settings.autoBackup.value) return false;
    if (!isBackupDue(settings.lastBackupAt.value, now())) return false;
    await backupNow();
    return true;
  }

  /// Writes a backup, records its time and deletes the old files. A second
  /// call while a backup is running waits for that backup.
  Future<void> backupNow() =>
      _running ??= _write().whenComplete(() => _running = null);

  Future<void> _write() async {
    final at = now();
    final json = await exportJson();
    await store.write(backupFileName(at), json);
    await settings.setLastBackupAt(at);
    await _deleteStale();
  }

  Future<void> _deleteStale() async {
    for (final name in staleBackups(await store.list())) {
      try {
        await store.delete(name);
      } on FileSystemException {
        // Cleanup only: the new backup is already written.
      }
    }
  }
}
