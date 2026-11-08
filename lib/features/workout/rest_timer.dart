import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import 'rest_alarm.dart';

/// One running rest, started by a logged set.
@immutable
class RestState {
  const RestState({
    required this.sessionId,
    required this.sessionExerciseId,
    required this.exerciseName,
    required this.endsAt,
    required this.totalSeconds,
  });

  final int sessionId;
  final int sessionExerciseId;
  final String exerciseName;
  final DateTime endsAt;
  final int totalSeconds;
}

/// The rest countdown of the app. It lives above every screen, so a rest
/// goes on when the user leaves the workout or the app goes to background.
///
/// The [RestAlarm] gives the only alert at the end of a rest. The countdown
/// in the app only ends the rest, so the user never gets two alerts.
class RestTimer extends ChangeNotifier {
  /// [now] defaults to the zone clock, read on each call, so widget tests
  /// control it with the fake clock of `flutter_test`.
  RestTimer(this._alarm, {DateTime Function()? now})
    : _now = now ?? (() => clock.now());

  final RestAlarm _alarm;
  final DateTime Function() _now;
  Timer? _end;
  RestState? _rest;
  bool _permissionAsked = false;

  /// The running rest, or `null`.
  RestState? get rest => _rest;

  /// The time left of the running rest; zero when no rest runs.
  Duration get left {
    final rest = _rest;
    if (rest == null) return Duration.zero;
    final left = rest.endsAt.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Starts a rest of [seconds] and schedules its alarm with [alarm]. It
  /// replaces a running rest and its alarm.
  void start({
    required int sessionId,
    required int sessionExerciseId,
    required String exerciseName,
    required int seconds,
    required RestAlarmText alarm,
    required bool sound,
    required bool vibration,
  }) {
    final rest = RestState(
      sessionId: sessionId,
      sessionExerciseId: sessionExerciseId,
      exerciseName: exerciseName,
      endsAt: _now().add(Duration(seconds: seconds)),
      totalSeconds: seconds,
    );
    _rest = rest;
    unawaited(_alarm.schedule(rest.endsAt, alarm, sound: sound, vibration: vibration));
    _schedule();
    notifyListeners();
  }

  /// Asks for the notification permission at the first call of the app run.
  /// Returns true at that call when the alarm cannot show, so the user sees
  /// the warning one time.
  Future<bool> alarmBlockedFirstTime() async {
    if (_permissionAsked) return false;
    _permissionAsked = true;
    return !await _alarm.requestPermission();
  }

  /// Stops the rest and removes its alarm.
  void skip() {
    if (_rest == null) return;
    _end?.cancel();
    _rest = null;
    unawaited(_alarm.cancel());
    notifyListeners();
  }

  /// Stops the rest of a finished or deleted session and removes its alarm.
  void clearSession(int sessionId) {
    if (_rest?.sessionId == sessionId) skip();
  }

  /// The [Timer] uses a clock that stops while the phone sleeps, so after a
  /// resume the end time is checked again against the wall clock.
  void resync() {
    if (_rest != null) _schedule();
  }

  void _schedule() {
    _end?.cancel();
    _end = Timer(left, _finish);
  }

  /// The alarm rings by itself at the end, so it stays scheduled.
  void _finish() {
    if (_rest == null) return;
    _rest = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }
}
