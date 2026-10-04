import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import 'session_effects.dart';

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
class RestTimer extends ChangeNotifier {
  /// [now] defaults to the zone clock, read on each call, so widget tests
  /// control it with the fake clock of `flutter_test`.
  RestTimer(this._effects, {DateTime Function()? now})
    : _now = now ?? (() => clock.now());

  final SessionEffects _effects;
  final DateTime Function() _now;
  Timer? _end;
  RestState? _rest;

  /// The running rest, or `null`.
  RestState? get rest => _rest;

  /// The time left of the running rest; zero when no rest runs.
  Duration get left {
    final rest = _rest;
    if (rest == null) return Duration.zero;
    final left = rest.endsAt.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Starts a rest of [seconds]. It replaces a running rest.
  void start({
    required int sessionId,
    required int sessionExerciseId,
    required String exerciseName,
    required int seconds,
  }) {
    _rest = RestState(
      sessionId: sessionId,
      sessionExerciseId: sessionExerciseId,
      exerciseName: exerciseName,
      endsAt: _now().add(Duration(seconds: seconds)),
      totalSeconds: seconds,
    );
    _schedule();
    notifyListeners();
  }

  /// Stops the rest without the alert.
  void skip() {
    if (_rest == null) return;
    _end?.cancel();
    _rest = null;
    notifyListeners();
  }

  /// Stops the rest of a finished or deleted session without the alert.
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

  void _finish() {
    if (_rest == null) return;
    _rest = null;
    notifyListeners();
    _effects.alertRestFinished();
  }

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }
}
