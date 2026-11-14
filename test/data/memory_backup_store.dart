import 'package:gym_way/data/auto_backup.dart';

/// A [BackupStore] that keeps the files in memory.
class MemoryBackupStore implements BackupStore {
  MemoryBackupStore([Map<String, String>? files]) : files = {...?files};

  /// The file contents by file name.
  final Map<String, String> files;

  @override
  Future<List<String>> list() async => files.keys.toList();

  @override
  Future<void> write(String name, String contents) async =>
      files[name] = contents;

  @override
  Future<void> delete(String name) async => files.remove(name);
}
