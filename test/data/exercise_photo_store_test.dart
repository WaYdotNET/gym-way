import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/exercise_photo_store.dart';

const _bytes = [0xFF, 0xD8, 0x01, 0x02, 0xFF, 0xD9];

void main() {
  late Directory root;
  late ExercisePhotoStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('photo_store_test');
    store = ExercisePhotoStore(Directory('${root.path}/photos'));
  });

  tearDown(() => root.delete(recursive: true));

  test('save creates the directory and returns a readable .jpg name', () async {
    final name = await store.save(_bytes);

    expect(name, endsWith('.jpg'));
    expect(await store.fileFor(name).readAsBytes(), _bytes);
  });

  test('two saves get different names', () async {
    final first = await store.save(_bytes);
    final second = await store.save(_bytes);

    expect(second, isNot(first));
  });

  test('delete removes the file', () async {
    final name = await store.save(_bytes);

    await store.delete(name);

    expect(store.fileFor(name).existsSync(), isFalse);
  });

  test('delete of a missing file does not throw', () async {
    await expectLater(store.delete('missing.jpg'), completes);
  });

  test('exported photos import into another store unchanged', () async {
    final name = await store.save(_bytes);
    final other = ExercisePhotoStore(Directory('${root.path}/restored'));

    await other.importBase64(await store.exportBase64([name, 'missing.jpg']));

    expect(await other.fileFor(name).readAsBytes(), _bytes);
  });

  test('export leaves out missing files', () async {
    expect(await store.exportBase64(['missing.jpg']), isEmpty);
  });

  test('import rejects a name that leaves the photo directory', () async {
    final result = store.importBase64({'../escape.jpg': 'AA=='});

    await expectLater(result, throwsFormatException);
    expect(File('${root.path}/escape.jpg').existsSync(), isFalse);
  });
}
