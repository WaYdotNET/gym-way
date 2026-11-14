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
  AppSettings._(this._prefs);

  static const _layoutKey = 'workoutLayout';
  static const _textScaleKey = 'textScale';
  static const _lastSeenVersionKey = 'lastSeenVersion';
  static const _alarmSoundKey = 'alarmSound';
  static const _alarmVibrationKey = 'alarmVibration';
  static const _themeModeKey = 'themeMode';
  static const _bodyFigureKey = 'bodyFigure';
  static const _weightStepKey = 'weightStep';
  static const _autoBackupKey = 'autoBackup';
  static const _lastBackupAtKey = 'lastBackupAt';
  static const _remindersKey = 'reminders';
  static const _reminderDaysKey = 'reminderDays';
  static const _reminderMinutesKey = 'reminderMinutes';

  /// Text size choices, as factors of the system text size.
  static const textScales = [1.0, 1.2, 1.4];

  /// Weight step choices in kg for the progression of the first set and the
  /// lighter weight of the following sets.
  static const weightSteps = [1.0, 1.25, 2.5, 5.0];
  static const _defaultWeightStep = 2.5;

  /// Monday, Wednesday and Friday, as [DateTime.weekday] values.
  static const defaultReminderDays = {
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday,
  };
  static const defaultReminderTime = TimeOfDay(hour: 18, minute: 0);

  final SharedPreferencesAsync _prefs;
  final ValueNotifier<WorkoutLayout> workoutLayout = ValueNotifier(
    WorkoutLayout.cards,
  );
  final ValueNotifier<double> textScale = ValueNotifier(1.0);
  final ValueNotifier<bool> alarmSound = ValueNotifier(true);
  final ValueNotifier<bool> alarmVibration = ValueNotifier(true);
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);
  final ValueNotifier<BodyFigure> bodyFigure = ValueNotifier(BodyFigure.male);
  final ValueNotifier<double> weightStep = ValueNotifier(_defaultWeightStep);

  /// True when the app writes a backup to the shared storage every week.
  final ValueNotifier<bool> autoBackup = ValueNotifier(false);

  /// The time of the last backup in the shared storage. Null before the
  /// first one.
  final ValueNotifier<DateTime?> lastBackupAt = ValueNotifier(null);

  /// True when the weekly workout reminders are on.
  final ValueNotifier<bool> reminders = ValueNotifier(false);

  /// The days of the reminders, as [DateTime.weekday] values.
  final ValueNotifier<Set<int>> reminderDays = ValueNotifier(
    defaultReminderDays,
  );
  final ValueNotifier<TimeOfDay> reminderTime = ValueNotifier(
    defaultReminderTime,
  );
  String? _lastSeenVersion;

  /// The app version of the last `Novità` check. Null on a fresh install.
  String? get lastSeenVersion => _lastSeenVersion;

  /// Reads the stored values. A missing or unknown value keeps its default.
  static Future<AppSettings> load(SharedPreferencesAsync prefs) async {
    final settings = AppSettings._(prefs);
    settings._lastSeenVersion = await prefs.getString(_lastSeenVersionKey);
    await settings._loadDisplay();
    await settings._loadAlarm();
    await settings._loadBackup();
    await settings._loadReminders();
    return settings;
  }

  Future<void> _loadDisplay() async {
    final layout = await _prefs.getString(_layoutKey);
    workoutLayout.value =
        WorkoutLayout.values.asNameMap()[layout] ?? WorkoutLayout.cards;
    textScale.value = _allowedScale(await _prefs.getDouble(_textScaleKey));
    final theme = await _prefs.getString(_themeModeKey);
    themeMode.value = ThemeMode.values.asNameMap()[theme] ?? ThemeMode.system;
    final figure = await _prefs.getString(_bodyFigureKey);
    bodyFigure.value = BodyFigure.values.asNameMap()[figure] ?? BodyFigure.male;
    final step = await _prefs.getDouble(_weightStepKey);
    weightStep.value = _allowedWeightStep(step);
  }

  Future<void> _loadAlarm() async {
    alarmSound.value = await _prefs.getBool(_alarmSoundKey) ?? true;
    alarmVibration.value = await _prefs.getBool(_alarmVibrationKey) ?? true;
  }

  Future<void> _loadBackup() async {
    autoBackup.value = await _prefs.getBool(_autoBackupKey) ?? false;
    final lastBackup = await _prefs.getInt(_lastBackupAtKey);
    lastBackupAt.value = lastBackup == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lastBackup);
  }

  Future<void> _loadReminders() async {
    reminders.value = await _prefs.getBool(_remindersKey) ?? false;
    final days = await _prefs.getStringList(_reminderDaysKey);
    reminderDays.value = days == null
        ? defaultReminderDays
        : _allowedDays(days.map(int.tryParse).nonNulls);
    final minutes = await _prefs.getInt(_reminderMinutesKey);
    reminderTime.value = minutes == null
        ? defaultReminderTime
        : _timeOfMinutes(minutes);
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

  Future<void> setAutoBackup(bool enabled) async {
    autoBackup.value = enabled;
    await _prefs.setBool(_autoBackupKey, enabled);
  }

  Future<void> setLastBackupAt(DateTime at) async {
    lastBackupAt.value = at;
    await _prefs.setInt(_lastBackupAtKey, at.millisecondsSinceEpoch);
  }

  Future<void> setReminders(bool enabled) async {
    reminders.value = enabled;
    await _prefs.setBool(_remindersKey, enabled);
  }

  /// Values that are not a [DateTime.weekday] are dropped.
  Future<void> setReminderDays(Set<int> days) async {
    final allowed = _allowedDays(days);
    reminderDays.value = allowed;
    final stored = [for (final day in allowed.toList()..sort()) '$day'];
    await _prefs.setStringList(_reminderDaysKey, stored);
  }

  static Set<int> _allowedDays(Iterable<int> days) => {
    for (final day in days)
      if (day >= DateTime.monday && day <= DateTime.sunday) day,
  };

  Future<void> setReminderTime(TimeOfDay time) async {
    reminderTime.value = time;
    await _prefs.setInt(_reminderMinutesKey, time.hour * 60 + time.minute);
  }

  static TimeOfDay _timeOfMinutes(int minutes) {
    final inDay = minutes % (24 * 60);
    return TimeOfDay(hour: inDay ~/ 60, minute: inDay % 60);
  }
}
