/// The free-exercise-db fields of one catalog entry that the substitution
/// score reads.
class CatalogTraits {
  const CatalogTraits({
    required this.id,
    required this.name,
    required this.primary,
    this.secondary = const [],
    this.equipment,
    this.force,
    this.mechanic,
    this.level,
    this.category,
  });

  /// Reads one entry of `assets/exercise_catalog.json`. [muscle] replaces
  /// the primary muscle of an entry with a wrong label.
  factory CatalogTraits.fromJson(Map<String, dynamic> json, {String? muscle}) {
    return CatalogTraits(
      id: json['id'] as String,
      name: json['name'] as String,
      primary: muscle ?? json['muscle'] as String?,
      secondary: (json['secondary'] as List? ?? const []).cast<String>(),
      equipment: json['equipment'] as String?,
      force: json['force'] as String?,
      mechanic: json['mechanic'] as String?,
      level: json['level'] as String?,
      category: json['category'] as String?,
    );
  }

  final String id;
  final String name;
  final String? primary;
  final List<String> secondary;
  final String? equipment;
  final String? force;
  final String? mechanic;
  final String? level;
  final String? category;
}

/// The equipment of the gym. Bands and kettlebells are not in it.
const _gymEquipment = {
  'machine',
  'cable',
  'dumbbell',
  'barbell',
  'e-z curl bar',
  'body only',
};

/// Gear that the `equipment` field sometimes omits, found in the name.
final _missingGear = RegExp(
  'bosu|ball|band|towel|chain|partner|kettlebell|plate',
);

/// Equipment and posture words, which say nothing about the movement.
const _postureWords = {
  'dumbbell',
  'dumbbells',
  'barbell',
  'cable',
  'cables',
  'machine',
  'leverage',
  'seated',
  'standing',
  'lying',
  'with',
  'the',
  'and',
  'smith',
  'one',
  'arm',
  'alternate',
  'alternating',
  'grip',
  'bench',
  'flat',
  'attachment',
};

/// Free equipment that is rarely busy, so it is the better swap.
const _freeEquipment = {'dumbbell', 'cable', 'body only'};

const _levels = {'beginner': 0, 'intermediate': 1, 'expert': 2};

/// The catalog ids of the best [limit] swaps for [original], best first.
///
/// A candidate must have the same primary muscle, a category of the same
/// kind, gym equipment and a level not above the original. Equal scores
/// sort by id, so the result is always the same.
List<String> rankAlternatives(
  CatalogTraits original,
  Iterable<CatalogTraits> catalog, {
  int limit = 3,
}) {
  final scored = [
    for (final candidate in catalog)
      if (_isCandidate(original, candidate))
        (id: candidate.id, score: _score(original, candidate)),
  ];
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.id.compareTo(b.id);
  });
  return [for (final entry in scored.take(limit)) entry.id];
}

/// The hard filters of the score.
bool _isCandidate(CatalogTraits original, CatalogTraits candidate) {
  if (candidate.id == original.id) return false;
  if (candidate.primary != original.primary) return false;
  if (!_sameKindOfCategory(original, candidate)) return false;
  if (!_isInGym(candidate)) return false;
  return _level(candidate) <= _level(original);
}

/// Cardio stays cardio. Strength moves see only strength and powerlifting
/// moves, so no stretch or jump is offered.
bool _sameKindOfCategory(CatalogTraits original, CatalogTraits candidate) {
  if (original.category == 'cardio') return candidate.category == 'cardio';
  return candidate.category == 'strength' ||
      candidate.category == 'powerlifting';
}

bool _isInGym(CatalogTraits candidate) {
  final hasGymEquipment = _gymEquipment.contains(candidate.equipment);
  return hasGymEquipment &&
      !_missingGear.hasMatch(candidate.name.toLowerCase());
}

int _level(CatalogTraits traits) => _levels[traits.level] ?? 0;

/// `force` has a low weight because its labels are not consistent for
/// isolation moves.
double _score(CatalogTraits original, CatalogTraits candidate) {
  final sameForce = candidate.force == original.force ? 1.0 : 0.0;
  final sameMechanic = candidate.mechanic == original.mechanic ? 3.0 : 0.0;
  final secondary = _jaccard(
    candidate.secondary.toSet(),
    original.secondary.toSet(),
  );
  final movement = _jaccard(
    _movementWords(candidate.name),
    _movementWords(original.name),
  );
  return sameForce +
      sameMechanic +
      2 * secondary +
      3 * movement +
      _equipmentScore(original, candidate);
}

/// Another machine is another station, so it gets a little. Free equipment
/// gets the most.
double _equipmentScore(CatalogTraits original, CatalogTraits candidate) {
  if (candidate.equipment == original.equipment) {
    return original.equipment == 'machine' ? 0.5 : 0;
  }
  return _freeEquipment.contains(candidate.equipment) ? 2 : 1;
}

/// Two empty sets have an index of 1.
double _jaccard(Set<String> a, Set<String> b) {
  final union = a.union(b);
  if (union.isEmpty) return 1;
  return a.intersection(b).length / union.length;
}

/// The lower-case name words with more than 2 letters, without equipment
/// and posture words: a proxy for the movement pattern.
Set<String> _movementWords(String name) {
  final words = name.toLowerCase().replaceAll(RegExp('[^a-z]'), ' ');
  return {
    for (final word in words.split(' '))
      if (word.length > 2 && !_postureWords.contains(word)) word,
  };
}

/// The curated swaps of [catalogId] first, then [computed], each id once.
List<String> alternativeIds({
  required String catalogId,
  required Map<String, List<String>> curated,
  required List<String> computed,
}) {
  final ids = <String>{...?curated[catalogId], ...computed};
  return ids.toList();
}
