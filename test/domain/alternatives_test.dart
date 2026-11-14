import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/domain/alternatives.dart';

CatalogTraits _traits(
  String id, {
  String primary = 'quadriceps',
  String equipment = 'machine',
  String level = 'beginner',
  String category = 'strength',
  String? name,
}) {
  return CatalogTraits(
    id: id,
    name: name ?? id,
    primary: primary,
    equipment: equipment,
    force: 'push',
    mechanic: 'compound',
    level: level,
    category: category,
  );
}

void main() {
  final legPress = _traits('Leg_Press', name: 'Leg Press');

  group('rankAlternatives', () {
    test('never returns a candidate with another primary muscle', () {
      final catalog = [_traits('Lying_Leg_Curls', primary: 'hamstrings')];

      expect(rankAlternatives(legPress, catalog), isEmpty);
    });

    test('never returns a stretch for a strength move', () {
      final catalog = [_traits('Quad_Stretch', category: 'stretching')];

      expect(rankAlternatives(legPress, catalog), isEmpty);
    });

    test('never returns a candidate above the original level', () {
      final catalog = [_traits('Sissy_Squat', level: 'expert')];

      expect(rankAlternatives(legPress, catalog), isEmpty);
    });

    test('never returns a candidate with gear that the gym lacks', () {
      final catalog = [
        _traits('Goblet_Squat', equipment: 'kettlebells'),
        _traits('Band_Squat', equipment: 'dumbbell', name: 'Band Squat'),
      ];

      expect(rankAlternatives(legPress, catalog), isEmpty);
    });

    test('ranks a dumbbell candidate above an equal barbell candidate', () {
      final catalog = [
        _traits('A_Barbell_Squat', equipment: 'barbell', name: 'Squat'),
        _traits('B_Dumbbell_Squat', equipment: 'dumbbell', name: 'Squat'),
      ];

      expect(rankAlternatives(legPress, catalog), [
        'B_Dumbbell_Squat',
        'A_Barbell_Squat',
      ]);
    });

    test('sorts equal scores by id', () {
      final catalog = [
        _traits('C_Squat', name: 'Squat'),
        _traits('A_Squat', name: 'Squat'),
        _traits('B_Squat', name: 'Squat'),
      ];

      expect(rankAlternatives(legPress, catalog), [
        'A_Squat',
        'B_Squat',
        'C_Squat',
      ]);
    });

    test('offers only cardio for a cardio machine', () {
      final treadmill = _traits('Walking_Treadmill', category: 'cardio');
      final catalog = [
        _traits('Leg_Extensions'),
        _traits('Bicycling_Stationary', category: 'cardio'),
      ];

      expect(rankAlternatives(treadmill, catalog), ['Bicycling_Stationary']);
    });
  });

  group('alternativeIds', () {
    test('puts the curated ids first, each id once', () {
      final ids = alternativeIds(
        catalogId: 'Leg_Press',
        curated: {
          'Leg_Press': ['Hack_Squat', 'Smith_Machine_Squat'],
        },
        computed: ['Dumbbell_Squat', 'Hack_Squat'],
      );

      expect(ids, ['Hack_Squat', 'Smith_Machine_Squat', 'Dumbbell_Squat']);
    });

    test('returns the computed ids without a curated entry', () {
      final ids = alternativeIds(
        catalogId: 'Leg_Press',
        curated: const {},
        computed: ['Dumbbell_Squat'],
      );

      expect(ids, ['Dumbbell_Squat']);
    });
  });
}
