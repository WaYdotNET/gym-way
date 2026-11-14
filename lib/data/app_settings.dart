import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the active workout shows its exercises.
enum WorkoutLayout {
  /// One expandable row per exercise.
  list,

  /// A grid of cards. A tap opens one card per exercise, with swipe between
  /// the exercises.
  cards,
}

/// The body of the muscle maps.
enum BodyFigure { male, female }

/// User preferences that live outside the database, so a backup import does
/// not reset them.
class AppSettings {
  AppSettings._(
    this._prefs,
    WorkoutLayout layout,
    double scale,
    this._lastSeenVersion,
    bool alarmSound,
    bool alarmVibration,
    ThemeMode themeMode,
    BodyFigure figure,
    double step,
  ) : workoutLayout = ValueNotifier(layout),
      textScale = ValueNotifier(scale),
      alarmSound = ValueNotifier(alarmSound),
      alarmVibration = ValueNotifier(alarmVibration),
      themeMode = ValueNotifier(themeMode),
      bodyFigure = ValueNotifier(figure),
      weightStep = ValueNotifier(step);

  static const _layoutKey = 'workoutLayout';
  static const _textScaleKey = 'textScale';
  static const _lastSeenVersionKey = 'lastSeenVersion';
  static const _alarmSoundKey = 'alarmSound';
  static const _alarmVibrationKey = 'alarmVibration';
  static const _themeModeKey = 'themeMode';
  static const _bodyFigureKey = 'bodyFigure';
  static const _weightStepKey = 'weightStep';

  /// Text size choices, as factors of the system text size.
  static const textScales = [1.0, 1.2, 1.4];

  /// Weight step choices in kg for the progression of the first set and the
  /// lighter weight of the following sets.
  static const weightSteps = [1.0, 1.25, 2.5, 5.0];
  static const _defaultWeightStep = 2.5;

  final SharedPreferencesAsync _prefs;
  final ValueNotifier<WorkoutLayout> workoutLayout;
  final ValueNotifier<double> textScale;
  final ValueNotifier<bool> alarmSound;
  final ValueNotifier<bool> alarmVibration;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<BodyFigure> bodyFigure;
  final ValueNotifier<double> weightStep;
  String? _lastSeenVersion;

  /// The app version of the last `Novità` check. Null on a fresh install.
  String? get lastSeenVersion => _lastSeenVersion;

  static Future<AppSettings> load(SharedPreferencesAsync prefs) async {
    final storedLayout = await prefs.getString(_layoutKey);
    final layout =
        WorkoutLayout.values.asNameMap()[storedLayout] ?? WorkoutLayout.cards;
    final scale = _allowedScale(await prefs.getDouble(_textScaleKey));
    final lastSeen = await prefs.getString(_lastSeenVersionKey);
    final sound = await prefs.getBool(_alarmSoundKey) ?? true;
    final vibration = await prefs.getBool(_alarmVibrationKey) ?? true;
    final storedTheme = await prefs.getString(_themeModeKey);
    final theme = ThemeMode.values.asNameMap()[storedTheme] ?? ThemeMode.system;
    final storedFigure = await prefs.getString(_bodyFigureKey);
    final figure =
        BodyFigure.values.asNameMap()[storedFigure] ?? BodyFigure.male;
    final step = _allowedWeightStep(await prefs.getDouble(_weightStepKey));
    return AppSettings._(
      prefs,
      layout,
      scale,
      lastSeen,
      sound,
      vibration,
      theme,
      figure,
      step,
    );
  }

  Future<void> setWorkoutLayout(WorkoutLayout layout) async {
    workoutLayout.value = layout;
    await _prefs.setString(_layoutKey, layout.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _prefs.setString(_themeModeKey, mode.name);
  }

  Future<void> setBodyFigure(BodyFigure figure) async {
    bodyFigure.value = figure;
    await _prefs.setString(_bodyFigureKey, figure.name);
  }

  Future<void> setAlarmSound(bool enabled) async {
    alarmSound.value = enabled;
    await _prefs.setBool(_alarmSoundKey, enabled);
  }

  Future<void> setAlarmVibration(bool enabled) async {
    alarmVibration.value = enabled;
    await _prefs.setBool(_alarmVibrationKey, enabled);
  }

  Future<void> setLastSeenVersion(String version) async {
    _lastSeenVersion = version;
    await _prefs.setString(_lastSeenVersionKey, version);
  }

  /// A value outside [textScales] falls back to the normal size.
  Future<void> setTextScale(double scale) async {
    final allowed = _allowedScale(scale);
    textScale.value = allowed;
    await _prefs.setDouble(_textScaleKey, allowed);
  }

  static double _allowedScale(double? scale) =>
      textScales.contains(scale) ? scale! : 1.0;

  /// A value outside [weightSteps] falls back to 2.5 kg.
  Future<void> setWeightStep(double step) async {
    final allowed = _allowedWeightStep(step);
    weightStep.value = allowed;
    await _prefs.setDouble(_weightStepKey, allowed);
  }

  static double _allowedWeightStep(double? step) =>
      weightSteps.contains(step) ? step! : _defaultWeightStep;
}
