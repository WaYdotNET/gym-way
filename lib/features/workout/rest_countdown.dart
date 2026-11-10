import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import 'rest_timer.dart';

/// Rebuilds [builder] when the rest starts, pauses, resumes or ends, and on
/// each second of a running rest. Every countdown of the app uses it.
class RestCountdown extends StatefulWidget {
  const RestCountdown({super.key, required this.builder});

  /// [rest] is `null` while no rest runs. [left] stays still while the rest
  /// is paused.
  final Widget Function(BuildContext context, RestState? rest, Duration left)
  builder;

  @override
  State<RestCountdown> createState() => _RestCountdownState();
}

class _RestCountdownState extends State<RestCountdown> {
  late final RestTimer _timer = AppScope.of(context).restTimer;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _timer.addListener(_onChange);
    _scheduleTick();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _timer.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    _scheduleTick();
    setState(() {});
  }

  /// The next tick falls where the shown second changes. A paused rest
  /// shows a frozen time, so it needs no tick.
  void _scheduleTick() {
    _tick?.cancel();
    final rest = _timer.rest;
    if (rest == null || rest.isPaused) return;
    final fraction =
        _timer.left.inMicroseconds % Duration.microsecondsPerSecond;
    final delay = Duration(
      microseconds: fraction == 0 ? Duration.microsecondsPerSecond : fraction,
    );
    _tick = Timer(delay, _onChange);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _timer.rest, _timer.left);
}

/// `01:30`, rounded up so the countdown shows `00:00` only at the end.
String formatCountdown(Duration left) {
  final whole = (left.inMilliseconds / 1000).ceil();
  final minutes = (whole ~/ 60).toString().padLeft(2, '0');
  final seconds = (whole % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
