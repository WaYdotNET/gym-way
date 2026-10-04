import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the active workout shows its exercises.
enum WorkoutLayout {
  /// One expandable row per exercise.
  list,

  /// A grid of cards. A tap opens one card per exercise, with swipe between
  /// the exercises.
  cards,
}

/// User preferences that live outside the database, so a backup import does
/// not reset them.
class AppSettings {
  AppSettings._(this._prefs, WorkoutLayout layout, double scale)
    : workoutLayout = ValueNotifier(layout),
      textScale = ValueNotifier(scale);

  static const _layoutKey = 'workoutLayout';
  static const _textScaleKey = 'textScale';

  /// Text size choices, as factors of the system text size.
  static const textScales = [1.0, 1.2, 1.4];

  final SharedPreferencesAsync _prefs;
  final ValueNotifier<WorkoutLayout> workoutLayout;
  final ValueNotifier<double> textScale;

  static Future<AppSettings> load(SharedPreferencesAsync prefs) async {
    final storedLayout = await prefs.getString(_layoutKey);
    final layout =
        WorkoutLayout.values.asNameMap()[storedLayout] ?? WorkoutLayout.cards;
    final scale = _allowedScale(await prefs.getDouble(_textScaleKey));
    return AppSettings._(prefs, layout, scale);
  }

  Future<void> setWorkoutLayout(WorkoutLayout layout) async {
    workoutLayout.value = layout;
    await _prefs.setString(_layoutKey, layout.name);
  }

  /// A value outside [textScales] falls back to the normal size.
  Future<void> setTextScale(double scale) async {
    final allowed = _allowedScale(scale);
    textScale.value = allowed;
    await _prefs.setDouble(_textScaleKey, allowed);
  }

  static double _allowedScale(double? scale) =>
      textScales.contains(scale) ? scale! : 1.0;
}
