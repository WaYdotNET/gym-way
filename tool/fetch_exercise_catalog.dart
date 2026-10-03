// Builds the bundled exercise catalog from free-exercise-db (Unlicense).
//
// Run from the project root: dart run tool/fetch_exercise_catalog.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

const _source =
    'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main';
const _catalogFile = 'assets/exercise_catalog.json';
const _imageDir = 'assets/exercises';
const _maxSide = 240;
const _jpegQuality = 70;
const _concurrency = 8;

Future<void> main() async {
  final client = http.Client();
  try {
    final entries = await _fetchEntries(client);
    await Directory(_imageDir).create(recursive: true);
    await _writeCatalog(entries);
    final failed = await _fetchImages(client, entries);
    stdout.writeln('Catalog: ${entries.length} exercises, $_catalogFile');
    if (failed.isNotEmpty) stderr.writeln('Image failures: $failed');
  } finally {
    client.close();
  }
}

/// Catalog entries with at least one image, sorted by name.
Future<List<Map<String, dynamic>>> _fetchEntries(http.Client client) async {
  final body = await _get(client, '$_source/dist/exercises.json');
  final all = (jsonDecode(utf8.decode(body)) as List)
      .cast<Map<String, dynamic>>();
  final withImage = all.where((e) => (e['images'] as List).isNotEmpty).toList();
  withImage.sort((a, b) => (a['name'] as String).compareTo(b['name']));
  return withImage;
}

Future<void> _writeCatalog(List<Map<String, dynamic>> entries) async {
  final compact = [
    for (final e in entries)
      {
        'id': e['id'],
        'name': e['name'],
        'muscle': (e['primaryMuscles'] as List).first,
        'equipment': e['equipment'],
      },
  ];
  await File(_catalogFile).writeAsString(jsonEncode(compact));
}

/// Downloads every thumbnail with [_concurrency] parallel workers and returns
/// the ids that failed twice.
Future<List<String>> _fetchImages(
  http.Client client,
  List<Map<String, dynamic>> entries,
) async {
  final queue = entries.iterator;
  final failed = <String>[];
  Future<void> worker() async {
    while (queue.moveNext()) {
      final entry = queue.current;
      final ok = await _fetchImage(client, entry);
      if (!ok) failed.add(entry['id'] as String);
    }
  }

  await Future.wait([for (var i = 0; i < _concurrency; i++) worker()]);
  return failed;
}

Future<bool> _fetchImage(http.Client client, Map<String, dynamic> entry) async {
  final url = '$_source/exercises/${(entry['images'] as List).first}';
  try {
    final bytes = await _get(client, url);
    await File('$_imageDir/${entry['id']}.jpg').writeAsBytes(_thumbnail(bytes));
    return true;
  } on Exception catch (error) {
    stderr.writeln('${entry['id']}: $error');
    return false;
  }
}

List<int> _thumbnail(List<int> bytes) {
  final image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) throw const FormatException('undecodable image');
  final isLandscape = image.width >= image.height;
  final resized = isLandscape
      ? img.copyResize(image, width: _maxSide, interpolation: _smooth)
      : img.copyResize(image, height: _maxSide, interpolation: _smooth);
  return img.encodeJpg(resized, quality: _jpegQuality);
}

const _smooth = img.Interpolation.average;

/// GET with one retry, because a few raw.githubusercontent requests fail
/// transiently under parallel load.
Future<List<int>> _get(http.Client client, String url) async {
  try {
    return await _getOnce(client, url);
  } on Exception {
    return _getOnce(client, url);
  }
}

Future<List<int>> _getOnce(http.Client client, String url) async {
  final response = await client.get(Uri.parse(url));
  if (response.statusCode != 200) {
    throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
  }
  return response.bodyBytes;
}
