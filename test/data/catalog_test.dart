import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/alternatives_repository.dart';
import 'package:gym_way/data/catalog.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/plan_repository.dart';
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

  test(
    'a renamed catalog exercise keeps its name on the next launch',
    () async {
      final renamed = await _byName(db, 'Chest press');
      await PlanRepository(db).renameExercise(renamed!.id, 'Panca piana');
      final json = _catalog([
        {'id': 'Leverage_Chest_Press', 'name': 'Chest press'},
      ]);

      await insertCatalog(db, json);

      expect(await _byName(db, 'Chest press'), isNull);
      expect((await _byName(db, 'Panca piana'))?.id, renamed.id);
    },
  );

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

  test('a new catalog entry stores its description', () async {
    final json = _catalog([
      {'id': 'Pushups', 'name': 'Pushups', 'description': 'Lie down.'},
    ]);

    await insertCatalog(db, json);

    expect((await _byName(db, 'Pushups'))?.description, 'Lie down.');
  });

  test('every bundled catalog entry has a description', () async {
    final json = await File(catalogAsset).readAsString();
    final entries = (jsonDecode(json) as List).cast<Map<String, dynamic>>();

    final missing = entries.where((e) => e['description'] is! String);

    expect(missing, isEmpty);
  });

  test('the bundled squat lists its secondary muscles', () async {
    final json = await File(catalogAsset).readAsString();
    final entries = (jsonDecode(json) as List).cast<Map<String, dynamic>>();

    final squat = entries.singleWhere((e) => e['id'] == 'Barbell_Squat');

    expect(squat['secondary'], [
      'calves',
      'glutes',
      'hamstrings',
      'lower back',
    ]);
  });

  test('a new catalog entry is inserted with its secondary muscles', () async {
    final json = jsonEncode([
      {
        'id': 'Pushups',
        'name': 'Pushups',
        'muscle': 'chest',
        'secondary': ['shoulders', 'triceps'],
      },
    ]);

    await insertCatalog(db, json);

    final row = await _byName(db, 'Pushups');
    expect(row?.secondaryMuscleKeys, ['shoulders', 'triceps']);
  });

  group('fillMissingSecondaryMuscles', () {
    final catalogJson = jsonEncode([
      {
        'id': 'Leverage_Chest_Press',
        'secondary': ['shoulders', 'triceps'],
      },
      {'id': 'Seated_Cable_Rows', 'secondary': <String>[]},
    ]);

    Future<String> loadCatalog() async => catalogJson;

    test('sets the catalog keys on a seed exercise', () async {
      await fillMissingSecondaryMuscles(db, loadCatalog: loadCatalog);

      final row = await _byName(db, 'Chest press');
      expect(row?.secondaryMuscleKeys, ['shoulders', 'triceps']);
    });

    test('stores an empty list as an empty value, not NULL', () async {
      await fillMissingSecondaryMuscles(db, loadCatalog: loadCatalog);

      expect((await _byName(db, 'Pulley'))?.secondaryMuscles, '');
    });

    test('keeps NULL on an exercise that the user creates', () async {
      await PlanRepository(db).createExercise(name: 'Hip thrust');

      await fillMissingSecondaryMuscles(db, loadCatalog: loadCatalog);

      expect((await _byName(db, 'Hip thrust'))?.secondaryMuscles, isNull);
    });

    test('does not load the catalog again after a fill', () async {
      await fillMissingSecondaryMuscles(db, loadCatalog: loadCatalog);
      var loads = 0;

      await fillMissingSecondaryMuscles(
        db,
        loadCatalog: () async {
          loads++;
          return catalogJson;
        },
      );

      expect(loads, 0);
    });
  });

  group('fillMissingDescriptions', () {
    final catalogJson = _catalog([
      {'id': 'Leverage_Chest_Press', 'description': 'Sit down.'},
      {'id': 'Pushups', 'description': 'Lie down.'},
    ]);

    Future<String> loadCatalog() async => catalogJson;

    Future<void> clearDescription(String name) {
      final update = db.update(db.exercises)..where((e) => e.name.equals(name));
      return update.write(const ExercisesCompanion(description: Value(null)));
    }

    test('sets the Italian seed text on a seed exercise', () async {
      await clearDescription('Chest press');

      await fillMissingDescriptions(db, loadCatalog: loadCatalog);

      final row = await _byName(db, 'Chest press');
      expect(row?.description, seedDescriptions['Leverage_Chest_Press']);
    });

    test('sets the catalog text on a catalog exercise', () async {
      await insertCatalog(
        db,
        _catalog([
          {'id': 'Pushups', 'name': 'Pushups'},
        ]),
      );

      await fillMissingDescriptions(db, loadCatalog: loadCatalog);

      expect((await _byName(db, 'Pushups'))?.description, 'Lie down.');
    });

    test('keeps a description that the user cleared', () async {
      final row = await _byName(db, 'Chest press');
      await PlanRepository(db).setExerciseDescription(row!.id, '');
      await clearDescription('Pulley');

      await fillMissingDescriptions(db, loadCatalog: loadCatalog);

      expect((await _byName(db, 'Chest press'))?.description, '');
    });

    test('does not load the catalog when no description is missing', () async {
      var loads = 0;

      await fillMissingDescriptions(
        db,
        loadCatalog: () async {
          loads++;
          return catalogJson;
        },
      );

      expect(loads, 0);
    });
  });

  group('bundled alternatives', () {
    late Map<String, Map<String, dynamic>> catalog;
    late Map<String, dynamic> file;
    late Map<String, String> overrides;

    setUpAll(() async {
      final entries = jsonDecode(await File(catalogAsset).readAsString());
      catalog = {
        for (final e in (entries as List).cast<Map<String, dynamic>>())
          e['id'] as String: e,
      };
      file = jsonDecode(await File(alternativesAsset).readAsString());
      overrides = muscleOverrides(file);
    });

    Map<String, List<String>> curated() => curatedAlternatives(file);

    String? muscleOf(String id) => overrides[id] ?? catalog[id]?['muscle'];

    test('every key and value is a catalog entry', () {
      final ids = {
        for (final MapEntry(:key, :value) in curated().entries) ...[
          key,
          ...value,
        ],
        ...overrides.keys,
      };

      final missing = ids.where((id) => !catalog.containsKey(id));

      expect(missing, isEmpty);
    });

    test('every value has the primary muscle of its key', () {
      final wrong = [
        for (final MapEntry(:key, :value) in curated().entries)
          for (final id in value)
            if (muscleOf(id) != muscleOf(key)) '$key -> $id',
      ];

      expect(wrong, isEmpty);
    });

    test('no value needs bands or kettlebells', () {
      final values = curated().values.expand((ids) => ids);

      final wrong = values.where(
        (id) => {'bands', 'kettlebells'}.contains(catalog[id]?['equipment']),
      );

      expect(wrong, isEmpty);
    });

    test('every catalog entry lists its category', () {
      final missing = catalog.values.where((e) => e['category'] is! String);

      expect(missing, isEmpty);
    });
  });
}
