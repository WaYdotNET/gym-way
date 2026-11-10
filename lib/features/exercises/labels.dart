import '../../data/app_settings.dart';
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

/// ICU select keys and asset names must be identifiers, while catalog
/// values contain spaces and dashes (`lower back`, `e-z curl bar`).
String _selectKey(String value) => value.replaceAll(RegExp('[^a-z]'), '_');

String muscleLabel(AppLocalizations l10n, String? muscle) =>
    l10n.muscleName(_selectKey(muscle ?? 'other'));

String equipmentLabel(AppLocalizations l10n, String? equipment) =>
    l10n.equipmentName(_selectKey(equipment ?? 'other'));

/// Front and back body map of a catalog muscle on [figure], written by
/// `tool/render_muscle_maps.ts`.
String muscleMapAsset(String muscle, BodyFigure figure) {
  final suffix = figure == BodyFigure.female ? '_female' : '';
  return 'assets/muscles/muscle_${_selectKey(muscle)}$suffix.svg';
}
