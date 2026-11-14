import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/alternatives.dart';
import 'catalog.dart';
import 'database.dart';

/// Hand-picked swaps for the common machines, best first, and the muscle
/// fixes for catalog entries with a wrong label.
const alternativesAsset = 'assets/exercise_alternatives.json';

/// How many swaps the sheet offers.
const _shownAlternatives = 3;

/// Computed swaps to rank before the session exercises are dropped.
const _rankedAlternatives = 12;

/// The two assets, parsed once.
class _AlternativesData {
  const _AlternativesData({required this.traits, required this.curated});

  final Map<String, CatalogTraits> traits;
  final Map<String, List<String>> curated;
}

/// Finds the exercises that can stand in for a busy one: the curated swaps
/// first, then the computed ones. It reads the assets on first use and
/// keeps them in memory.
class AlternativesRepository {
  AlternativesRepository(
    this._db, {
    Future<String> Function(String key)? loadAsset,
  }) : _loadAsset = loadAsset ?? _loadUncached;

  /// This repository keeps the parsed data, so the bundle does not need to
  /// keep the large catalog text too.
  static Future<String> _loadUncached(String key) =>
      rootBundle.loadString(key, cache: false);

  final AppDatabase _db;
  final Future<String> Function(String key) _loadAsset;
  Future<_AlternativesData>? _data;

  static final _perDatabase = Expando<AlternativesRepository>();

  /// One repository per database, so the assets load once per app run.
  static AlternativesRepository of(AppDatabase db) =>
      _perDatabase[db] ??= AlternativesRepository(db);

  /// At most 3 exercises that can replace [exercise], best first, without
  /// [excludeIds]. An exercise outside the catalog gets the computed swaps
  /// of its primary muscle, or none without a muscle.
  Future<List<Exercise>> alternativesFor(
    Exercise exercise, {
    required Set<int> excludeIds,
  }) async {
    final data = await (_data ??= _load());
    final original = data.traits[exercise.catalogId] ?? _traitsOf(exercise);
    if (original == null) return const [];
    final computed = rankAlternatives(
      original,
      data.traits.values,
      limit: _rankedAlternatives,
    );
    final ids = alternativeIds(
      catalogId: original.id,
      curated: data.curated,
      computed: computed,
    );
    return _byCatalogIds(ids, {...excludeIds, exercise.id});
  }

  /// The exercises of [ids] in that order, without [excludeIds].
  Future<List<Exercise>> _byCatalogIds(
    List<String> ids,
    Set<int> excludeIds,
  ) async {
    final query = _db.select(_db.exercises)
      ..where((e) => e.catalogId.isIn(ids));
    final rows = {for (final row in await query.get()) row.catalogId: row};
    final ordered = [for (final id in ids) ?rows[id]];
    return ordered
        .where((e) => !excludeIds.contains(e.id))
        .take(_shownAlternatives)
        .toList();
  }

  /// Traits for an exercise that the user created. Its level is unknown, so
  /// the swaps stop at intermediate.
  CatalogTraits? _traitsOf(Exercise exercise) {
    final muscle = exercise.primaryMuscle;
    if (muscle == null) return null;
    return CatalogTraits(
      id: '',
      name: exercise.name,
      primary: muscle,
      equipment: exercise.equipment,
      level: 'intermediate',
      category: 'strength',
    );
  }

  Future<_AlternativesData> _load() async {
    final catalog = jsonDecode(await _loadAsset(catalogAsset)) as List;
    final file = jsonDecode(await _loadAsset(alternativesAsset));
    final overrides = muscleOverrides(file as Map<String, dynamic>);
    return _AlternativesData(
      traits: _traitsById(catalog.cast(), overrides),
      curated: curatedAlternatives(file),
    );
  }

  static Map<String, CatalogTraits> _traitsById(
    List<Map<String, dynamic>> catalog,
    Map<String, String> overrides,
  ) {
    return {
      for (final entry in catalog)
        entry['id'] as String: CatalogTraits.fromJson(
          entry,
          muscle: overrides[entry['id']],
        ),
    };
  }
}

/// The hand-picked swaps of the alternatives file, keyed by catalog id.
Map<String, List<String>> curatedAlternatives(
  Map<String, dynamic> alternativesFile,
) {
  final alternatives = alternativesFile['alternatives'] as Map;
  return {
    for (final MapEntry(:key, :value) in alternatives.entries)
      key as String: (value as List).cast<String>(),
  };
}

/// The primary muscle fixes of the alternatives file, keyed by catalog id.
Map<String, String> muscleOverrides(Map<String, dynamic> alternativesFile) {
  final overrides = alternativesFile['overrides'] as Map? ?? const {};
  return {
    for (final MapEntry(:key, :value) in overrides.entries)
      key as String: (value as Map)['muscle'] as String,
  };
}
