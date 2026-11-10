import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import 'rest_alarm.dart';

/// One rest, started by a logged set. It runs until [endsAt], or it stands
/// still with [pausedLeft] to run.
@immutable
class RestState {
  const RestState({
    required this.sessionId,
    required this.sessionExerciseId,
    required this.exerciseName,
    required this.endsAt,
    required this.totalSeconds,
    this.pausedLeft,
  });

  final int sessionId;
  final int sessionExerciseId;
  final String exerciseName;

  /// The end of the rest while it runs. A paused rest ignores it.
  final DateTime endsAt;
  final int totalSeconds;

  /// The time left when the user paused the rest, or `null` while it runs.
  final Duration? pausedLeft;

  bool get isPaused => pausedLeft != null;

  /// This rest, stopped with [left] still to run.
  RestState pausedWith(Duration left) => RestState(
    sessionId: sessionId,
    sessionExerciseId: sessionExerciseId,
    exerciseName: exerciseName,
    endsAt: endsAt,
    totalSeconds: totalSeconds,
    pausedLeft: left,
  );

  /// This rest, running until [end].
  RestState runningUntil(DateTime end) => RestState(
    sessionId: sessionId,
    sessionExerciseId: sessionExerciseId,
    exerciseName: exerciseName,
    endsAt: end,
    totalSeconds: totalSeconds,
  );
}

/// The texts and the alert kind of the alarm of a rest, kept to schedule
/// the alarm again when a paused rest restarts.
typedef _AlarmSetup = ({RestAlarmText text, bool sound, bool vibration});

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
  _AlarmSetup? _alarmSetup;
  bool _permissionAsked = false;

  /// The running or paused rest, or `null`.
  RestState? get rest => _rest;

  /// The time left of the rest: frozen while it is paused, zero when no rest
  /// runs.
  Duration get left {
    final rest = _rest;
    if (rest == null) return Duration.zero;
    final paused = rest.pausedLeft;
    if (paused != null) return paused;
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
    _alarmSetup = (text: alarm, sound: sound, vibration: vibration);
    _scheduleAlarm(rest.endsAt);
    _schedule();
    notifyListeners();
  }

  /// Stops the countdown of the running rest at its time left and removes
  /// its alarm. A paused or ended rest stays as it is.
  void pause() {
    final rest = _rest;
    final left = this.left;
    if (rest == null || rest.isPaused || left == Duration.zero) return;
    _end?.cancel();
    _rest = rest.pausedWith(left);
    unawaited(_alarm.cancel());
    notifyListeners();
  }

  /// Restarts a paused rest from its time left and schedules its alarm at
  /// the new end.
  void resume() {
    final rest = _rest;
    final left = rest?.pausedLeft;
    if (rest == null || left == null) return;
    final running = rest.runningUntil(_now().add(left));
    _rest = running;
    _scheduleAlarm(running.endsAt);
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
    final rest = _rest;
    if (rest == null || rest.isPaused) return;
    _schedule();
  }

  void _schedule() {
    _end?.cancel();
    _end = Timer(left, _finish);
  }

  void _scheduleAlarm(DateTime at) {
    final setup = _alarmSetup;
    if (setup == null) return;
    unawaited(
      _alarm.schedule(
        at,
        setup.text,
        sound: setup.sound,
        vibration: setup.vibration,
      ),
    );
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
