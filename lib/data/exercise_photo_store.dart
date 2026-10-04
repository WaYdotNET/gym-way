import 'dart:convert';
import 'dart:io';

/// Stores the user exercise photos as files in one directory.
///
/// The database keeps only the file name, because the app documents
/// directory path changes between installs.
class ExercisePhotoStore {
  ExercisePhotoStore(this._dir);

  final Directory _dir;

  /// Writes [bytes] to a new file and returns its name.
  Future<String> save(List<int> bytes) async {
    await _dir.create(recursive: true);
    final fileName = await _unusedName();
    await fileFor(fileName).writeAsBytes(bytes, flush: true);
    return fileName;
  }

  Future<String> _unusedName() async {
    var millis = DateTime.now().millisecondsSinceEpoch;
    while (await fileFor('$millis.jpg').exists()) {
      millis++;
    }
    return '$millis.jpg';
  }

  File fileFor(String fileName) => File('${_dir.path}/$fileName');

  /// Deletes the photo. A missing file is not an error.
  Future<void> delete(String fileName) async {
    final file = fileFor(fileName);
    if (await file.exists()) await file.delete();
  }

  /// Deletes every file of the photo directory whose name is not in [keep].
  Future<void> deleteAllExcept(Set<String> keep) async {
    if (!await _dir.exists()) return;
    await for (final entity in _dir.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File && !keep.contains(name)) await entity.delete();
    }
  }

  /// Reads the named photos as base64. Missing files are left out.
  Future<Map<String, String>> exportBase64(Iterable<String> fileNames) async {
    final photos = <String, String>{};
    for (final fileName in fileNames) {
      final file = fileFor(fileName);
      if (!await file.exists()) continue;
      photos[fileName] = base64Encode(await file.readAsBytes());
    }
    return photos;
  }

  /// Writes every photo of [photos] (file name → base64), replacing files
  /// with the same name.
  ///
  /// Throws [FormatException] for a name that is not a plain file name, so a
  /// crafted backup cannot write outside the photo directory.
  Future<void> importBase64(Map<String, String> photos) async {
    final unsafe = photos.keys.where((name) => !_plainName.hasMatch(name));
    if (unsafe.isNotEmpty) {
      throw FormatException('Invalid photo file name', unsafe.first);
    }
    await _dir.create(recursive: true);
    for (final MapEntry(key: fileName, value: data) in photos.entries) {
      await fileFor(fileName).writeAsBytes(base64Decode(data), flush: true);
    }
  }

  static final _plainName = RegExp(r'^[\w-]+\.jpg$');
}
