import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/database.dart';
import 'rest_alarm.dart';
import 'rest_timer.dart';

/// A rest as the store keeps it: the rest and the setup of its alarm.
typedef SavedRest = ({RestState rest, RestAlarmSetup alarm});

/// Keeps the running or paused rest outside the memory of the app, so the
/// rest is still there when Android stops the app during the rest.
class RestStore {
  RestStore(this._prefs);

  static const _key = 'activeRest';

  final SharedPreferencesAsync _prefs;

  /// Each write starts after the last one, so the writes reach the storage
  /// in the order of the calls.
  Future<void> _lastWrite = Future.value();

  /// Keeps [saved] in place of the stored rest.
  Future<void> save(SavedRest saved) =>
      _enqueue(() => _prefs.setString(_key, jsonEncode(_savedToJson(saved))));

  /// Removes the stored rest.
  Future<void> clear() => _enqueue(() => _prefs.remove(_key));

  /// The stored rest, or `null` when there is none or it cannot be read.
  Future<SavedRest?> load() async {
    await _lastWrite;
    final stored = await _prefs.getString(_key);
    if (stored == null) return null;
    return _savedFromJson(_decode(stored));
  }

  /// A failed write goes to the caller, and the next writes still run.
  Future<void> _enqueue(Future<void> Function() write) {
    final next = _lastWrite.then((_) => write());
    _lastWrite = next.catchError((Object _) {});
    return next;
  }
}

/// True when the session exercise of [rest] still exists, in its session,
/// and that session is not finished.
Future<bool> restSessionIsOpen(AppDatabase db, RestState rest) async {
  final exercises = db.sessionExercises;
  final sessions = db.workoutSessions;
  final query =
      db.select(exercises).join([
        innerJoin(sessions, sessions.id.equalsExp(exercises.sessionId)),
      ])..where(
        exercises.id.equals(rest.sessionExerciseId) &
            sessions.id.equals(rest.sessionId) &
            sessions.finishedAt.isNull(),
      );
  return await query.getSingleOrNull() != null;
}

/// An unreadable value counts as no rest, so it never stops the app start.
Object? _decode(String stored) {
  try {
    return jsonDecode(stored);
  } on FormatException {
    return null;
  }
}

Map<String, Object?> _savedToJson(SavedRest saved) => {
  'rest': _restToJson(saved.rest),
  'alarm': _alarmToJson(saved.alarm),
};

Map<String, Object?> _restToJson(RestState rest) => {
  'sessionId': rest.sessionId,
  'sessionExerciseId': rest.sessionExerciseId,
  'exerciseName': rest.exerciseName,
  'totalSeconds': rest.totalSeconds,
  'endsAtMs': rest.endsAt.millisecondsSinceEpoch,
  'pausedLeftMs': rest.pausedLeft?.inMilliseconds,
};

Map<String, Object?> _alarmToJson(RestAlarmSetup alarm) => {
  'channel': alarm.text.channel,
  'title': alarm.text.title,
  'body': alarm.text.body,
  'sound': alarm.sound,
  'vibration': alarm.vibration,
};

SavedRest? _savedFromJson(Object? json) {
  if (json case {'rest': final Object? rest, 'alarm': final Object? alarm}) {
    final restState = _restFromJson(rest);
    final alarmSetup = _alarmFromJson(alarm);
    if (restState == null || alarmSetup == null) return null;
    return (rest: restState, alarm: alarmSetup);
  }
  return null;
}

RestState? _restFromJson(Object? json) {
  if (json case {
    'sessionId': final int sessionId,
    'sessionExerciseId': final int sessionExerciseId,
    'exerciseName': final String exerciseName,
    'totalSeconds': final int totalSeconds,
    'endsAtMs': final int endsAtMs,
    'pausedLeftMs': final int? pausedLeftMs,
  }) {
    return RestState(
      sessionId: sessionId,
      sessionExerciseId: sessionExerciseId,
      exerciseName: exerciseName,
      endsAt: DateTime.fromMillisecondsSinceEpoch(endsAtMs),
      totalSeconds: totalSeconds,
      pausedLeft: pausedLeftMs == null
          ? null
          : Duration(milliseconds: pausedLeftMs),
    );
  }
  return null;
}

RestAlarmSetup? _alarmFromJson(Object? json) {
  if (json case {
    'channel': final String channel,
    'title': final String title,
    'body': final String body,
    'sound': final bool sound,
    'vibration': final bool vibration,
  }) {
    return (
      text: (channel: channel, title: title, body: body),
      sound: sound,
      vibration: vibration,
    );
  }
  return null;
}
