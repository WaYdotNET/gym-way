import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/catalog.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/seed.dart';

String _catalog(List<Map<String, String?>> entries) => jsonEncode(entries);

Future<Exercise?> _byName(AppDatabase db, String name) {
  final query = db.select(db.exercises)..where((e) => e.name.equals(name));
  return query.getSingleOrNull();
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(), onFirstCreate: insertSeedPlan);
  });

  tearDown(() => db.close());

  test(
    'a new catalog entry is inserted with its muscle and equipment',
    () async {
      final json = _catalog([
        {
          'id': 'Pushups',
          'name': 'Pushups',
          'muscle': 'chest',
          'equipment': null,
        },
      ]);

      await insertCatalog(db, json);

      final row = await _byName(db, 'Pushups');
      expect(
        (row?.catalogId, row?.primaryMuscle, row?.equipment),
        ('Pushups', 'chest', null),
      );
    },
  );

  test('an entry with a seed catalog id is skipped', () async {
    final json = _catalog([
      {
        'id': 'Butterfly',
        'name': 'Butterfly',
        'muscle': 'chest',
        'equipment': 'machine',
      },
    ]);

    await insertCatalog(db, json);

    expect(await _byName(db, 'Butterfly'), isNull);
    expect((await _byName(db, 'Pectoral Machine'))?.catalogId, 'Butterfly');
  });

  test('an entry with a seed name in another case is skipped', () async {
    final before = await db.select(db.exercises).get();
    final json = _catalog([
      {'id': 'Other_Id', 'name': 'CHEST PRESS', 'muscle': 'chest'},
    ]);

    await insertCatalog(db, json);

    expect((await db.select(db.exercises).get()).length, before.length);
  });

  test('every seed exercise is a bundled catalog entry', () async {
    final json = await File(catalogAsset).readAsString();

    await insertCatalog(db, json);

    final catalogCount = (jsonDecode(json) as List).length;
    final total = (await db.select(db.exercises).get()).length;
    expect(total, catalogCount);
  });

  test('every bundled catalog entry has a thumbnail asset', () async {
    final json = await File(catalogAsset).readAsString();
    final ids = (jsonDecode(json) as List).map((e) => e['id'] as String);

    final missing = ids.where(
      (id) => !File(catalogImageAsset(id)).existsSync(),
    );

    expect(missing, isEmpty);
  });
}
