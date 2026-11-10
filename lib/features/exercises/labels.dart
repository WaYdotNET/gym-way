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

/// Front and back body map with only the muscles of a catalog [muscle] on
/// [figure], over a transparent background. It goes on top of
/// [muscleBodyAsset]. `tool/render_muscle_maps.ts` writes both.
String muscleMapAsset(String muscle, BodyFigure figure) =>
    'assets/muscles/muscle_${_selectKey(muscle)}${_figureSuffix(figure)}.svg';

/// Front and back grey body of [figure], every muscle in the neutral fill.
String muscleBodyAsset(BodyFigure figure) =>
    'assets/muscles/muscle_body${_figureSuffix(figure)}.svg';

String _figureSuffix(BodyFigure figure) =>
    figure == BodyFigure.female ? '_female' : '';
