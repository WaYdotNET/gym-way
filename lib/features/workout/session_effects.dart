import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Device side effects of a running workout. Tests pass a fake.
abstract interface class SessionEffects {
  Future<void> keepScreenOn(bool on);
  Future<void> alertRestFinished();
}

class DeviceSessionEffects implements SessionEffects {
  const DeviceSessionEffects();

  @override
  Future<void> keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } on PlatformException {
      // Best effort: the workout still works with the screen timeout.
    }
  }

  /// Vibrates and plays the notification sound. `SystemSound.alert` is a
  /// no-op on Android and iOS, so the ringtone plugin gives the sound.
  @override
  Future<void> alertRestFinished() async {
    await _vibrate();
    await _playSound();
  }

  Future<void> _vibrate() async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(pattern: [0, 400, 200, 400]);
      }
    } on PlatformException {
      // Best effort: the alert also has a sound.
    }
  }

  Future<void> _playSound() async {
    try {
      await FlutterRingtonePlayer().playNotification();
    } on PlatformException {
      // Best effort: the alert also vibrates.
    }
  }
}
