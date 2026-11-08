import 'package:flutter/material.dart';
import '../../l10n/l10n.dart';

/// Primary muscle values of the free-exercise-db catalog.
const catalogMuscles = [
  'abdominals',
  'abductors',
  'adductors',
  'biceps',
  'calves',
  'chest',
  'forearms',
  'glutes',
  'hamstrings',
  'lats',
  'lower back',
  'middle back',
  'neck',
  'quadriceps',
  'shoulders',
  'traps',
  'triceps',
];

/// ICU select keys must be identifiers, while catalog values contain spaces
/// and dashes (`lower back`, `e-z curl bar`).
String _selectKey(String value) => value.replaceAll(RegExp('[^a-z]'), '_');

String muscleLabel(AppLocalizations l10n, String? muscle) =>
    l10n.muscleName(_selectKey(muscle ?? 'other'));

String equipmentLabel(AppLocalizations l10n, String? equipment) =>
    l10n.equipmentName(_selectKey(equipment ?? 'other'));

/// Widget that displays the muscle map image for a given muscle group.
/// Shows nothing when [muscle] is null.
class MuscleMap extends StatelessWidget {
  const MuscleMap({super.key, required this.muscle});

  final String? muscle;

  @override
  Widget build(BuildContext context) {
    if (muscle == null) return const SizedBox.shrink();
    return SizedBox(
      height: 40,
      child: Image.asset(
        'assets/muscles/muscle_$muscle.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      ),
    );
  }
}
