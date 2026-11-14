import 'package:gym_way/features/workout/workout_reminders.dart';

/// A [ReminderScheduler] that keeps the scheduled reminders in memory
/// instead of using the notification plugin.
class RecordingReminderScheduler implements ReminderScheduler {
  RecordingReminderScheduler({this.permitted = true});

  /// The answer of the user to the notification permission.
  final bool permitted;

  /// The scheduled reminders by notification id, in schedule order.
  final scheduled = <int, ({WeeklyReminder reminder, ReminderText text})>{};
  int permissionRequests = 0;

  @override
  Future<void> cancel(Iterable<int> ids) async {
    ids.forEach(scheduled.remove);
  }

  @override
  Future<void> scheduleWeekly(
    WeeklyReminder reminder,
    ReminderText text,
  ) async {
    scheduled[reminder.id] = (reminder: reminder, text: text);
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permitted;
  }
}
