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
  AppSettings._(this._prefs, WorkoutLayout layout)
    : workoutLayout = ValueNotifier(layout);

  static const _layoutKey = 'workoutLayout';

  final SharedPreferencesAsync _prefs;
  final ValueNotifier<WorkoutLayout> workoutLayout;

  static Future<AppSettings> load(SharedPreferencesAsync prefs) async {
    final stored = await prefs.getString(_layoutKey);
    final layout =
        WorkoutLayout.values.asNameMap()[stored] ?? WorkoutLayout.cards;
    return AppSettings._(prefs, layout);
  }

  Future<void> setWorkoutLayout(WorkoutLayout layout) async {
    workoutLayout.value = layout;
    await _prefs.setString(_layoutKey, layout.name);
  }
}
