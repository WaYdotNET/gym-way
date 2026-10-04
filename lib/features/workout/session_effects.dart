import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Device side effects of a running workout. Tests pass a fake.
abstract interface class SessionEffects {
  Future<void> keepScreenOn(bool on);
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
}
