import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';

/// The texts of the rest-end notification. The widget layer builds them,
/// because the localizations need a `BuildContext`.
typedef RestAlarmText = ({String channel, String title, String body});

/// The texts and the alert kind of the alarm of one rest.
typedef RestAlarmSetup = ({RestAlarmText text, bool sound, bool vibration});

/// The texts of the rest-end notification for [exercise].
RestAlarmText restAlarmText(AppLocalizations l10n, String exercise) => (
  channel: l10n.restAlarmChannel,
  title: l10n.restAlarmTitle,
  body: l10n.restAlarmBody(exercise),
);

/// The alarm at the end of a rest. The operating system shows it, so it
/// rings, vibrates and turns the screen on also when the app is in the
/// background or the phone is locked. Tests pass a fake.
abstract interface class RestAlarm {
  /// Shows the alarm at [at]. It replaces the scheduled alarm and removes
  /// the alarm of the last rest from the screen.
  Future<void> schedule(
    DateTime at,
    RestAlarmText text, {
    required bool sound,
    required bool vibration,
  });

  /// Removes the scheduled alarm, and the alarm on screen.
  Future<void> cancel();

  /// Asks for the notification permission when it is missing. Returns true
  /// when the alarm can show.
  Future<bool> requestPermission();
}

Future<AndroidFlutterLocalNotificationsPlugin?>? _androidNotifications;

/// The Android notification plugin, initialized once for the rest alarm and
/// the workout reminders. Null on another platform: the plugin throws when
/// the settings of the current platform are missing.
Future<AndroidFlutterLocalNotificationsPlugin?> androidNotifications() =>
    _androidNotifications ??= _initAndroidNotifications();

Future<AndroidFlutterLocalNotificationsPlugin?>
_initAndroidNotifications() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final android = FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  await android?.initialize(
    settings: const AndroidInitializationSettings('ic_launcher_monochrome'),
  );
  return android;
}

/// Asks for the notification permission when it is missing. Returns true
/// when the notifications can show. On another platform it returns true.
Future<bool> requestNotificationPermission(
  AndroidFlutterLocalNotificationsPlugin? android,
) async {
  if (android == null) return true;
  if (await android.areNotificationsEnabled() ?? false) return true;
  try {
    return await android.requestNotificationsPermission() ?? false;
  } on PlatformException {
    // The plugin refuses a second request while the first one is open.
    return false;
  }
}

class DeviceRestAlarm implements RestAlarm {
  DeviceRestAlarm._(this._android);

  /// The vibration of the alarm, in milliseconds: wait, then on/off pairs.
  static final _vibration = Int64List.fromList([0, 400, 200, 400, 200, 400]);

  /// Android fixes the sound, the vibration and the audio usage of a
  /// channel when it creates it. A change of these values needs a new id.
  static const _notificationId = 1;

  final AndroidFlutterLocalNotificationsPlugin? _android;

  /// On another platform than Android the alarm does nothing.
  static Future<DeviceRestAlarm> create() async =>
      DeviceRestAlarm._(await androidNotifications());

  /// The alarm of the last rest can still be on screen. Android treats a
  /// notification with the same id as an update and does not turn the
  /// screen on again, so the old notification goes away first.
  @override
  Future<void> schedule(
    DateTime at,
    RestAlarmText text, {
    required bool sound,
    required bool vibration,
  }) async {
    final android = _android;
    if (android == null) return;
    await android.cancel(id: _notificationId);
    await android.zonedSchedule(
      id: _notificationId,
      title: text.title,
      body: text.body,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details(text.channel, sound, vibration),
      scheduleMode: await _scheduleMode(android),
    );
  }

  /// Without the exact alarm permission, Android refuses an exact alarm.
  /// An inexact alarm can come late, but it still comes.
  Future<AndroidScheduleMode> _scheduleMode(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    final exact = await android.canScheduleExactNotifications() ?? false;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static const _timeout = Duration(seconds: 30);

  /// The alarm audio usage plays the sound on the alarm volume, so the
  /// silent mode of the ringer does not mute it. The full-screen intent
  /// turns the screen on.
  AndroidNotificationDetails _details(
    String channel,
    bool sound,
    bool vibration,
  ) {
    final channelId =
        'rest_end_alarm_v2_${sound ? "s" : "n"}_${vibration ? "v" : "n"}';
    return AndroidNotificationDetails(
      channelId,
      channel,
      importance: Importance.max,
      priority: Priority.max,
      sound: sound
          ? const UriAndroidNotificationSound(
              'content://settings/system/alarm_alert',
            )
          : null,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      vibrationPattern: vibration ? _vibration : null,
      enableVibration: vibration,
      playSound: sound,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      visibility: NotificationVisibility.public,
      timeoutAfter: _timeout.inMilliseconds,
    );
  }

  @override
  Future<void> cancel() async {
    await _android?.cancel(id: _notificationId);
  }

  @override
  Future<bool> requestPermission() => requestNotificationPermission(_android);
}
