import 'package:gym_way/features/workout/rest_alarm.dart';

/// A [RestAlarm] that records the calls instead of using the notification
/// plugin. [scheduled] is the alarm that would ring, or `null`.
class RecordingRestAlarm implements RestAlarm {
  RecordingRestAlarm({this.permitted = true});

  /// The answer of the user to the notification permission.
  final bool permitted;

  final calls = <String>[];
  ({DateTime at, RestAlarmText text, bool sound, bool vibration})? scheduled;
  int permissionRequests = 0;

  @override
  Future<void> schedule(
    DateTime at,
    RestAlarmText text, {
    required bool sound,
    required bool vibration,
  }) async {
    calls.add('schedule');
    scheduled = (at: at, text: text, sound: sound, vibration: vibration);
  }

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    scheduled = null;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permitted;
  }
}
