import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/app_settings.dart';
import '../../data/database.dart';
import '../../data/plan_repository.dart';
import '../../data/session_repository.dart';
import '../../domain/next_day.dart';
import '../../l10n/app_localizations.dart';
import 'rest_alarm.dart';

/// One weekly notification: [weekday] is a [DateTime.weekday] value.
typedef WeeklyReminder = ({int id, int weekday, int hour, int minute});

/// The texts of the reminder notifications.
typedef ReminderText = ({String channel, String title, String body});

/// The reminder of a weekday has the id `100 + weekday`, so the ids are
/// 101–107 and never meet the id of the rest alarm.
const _firstReminderId = 100;

/// The notification ids of all the reminders, Monday to Sunday.
final reminderIds = [
  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
    _firstReminderId + day,
];

/// The reminders of [days] at [time], in weekday order.
List<WeeklyReminder> weeklyReminders(Set<int> days, TimeOfDay time) => [
  for (final day in days.toList()..sort())
    (
      id: _firstReminderId + day,
      weekday: day,
      hour: time.hour,
      minute: time.minute,
    ),
];

/// `Giorno 2 — Schiena, Bicipiti, Addominali`, or the name alone when the
/// day has no focus.
String reminderDayLabel(PlanDay day) =>
    day.focus.isEmpty ? day.name : '${day.name} — ${day.focus}';

/// The texts of the reminders that announce [next], the next day of the
/// active plan.
ReminderText reminderText(AppLocalizations l10n, PlanDay? next) => (
  channel: l10n.reminderChannel,
  title: l10n.reminderTitle,
  body: next == null
      ? l10n.reminderBodyNoPlan
      : l10n.reminderBody(reminderDayLabel(next)),
);

/// The next day of the active plan, or null without an active plan or
/// without days.
Future<PlanDay?> nextPlannedDay(
  PlanRepository plans,
  SessionRepository sessions,
) async {
  final plan = await plans.watchActivePlan().first;
  if (plan == null) return null;
  final days = await plans.watchDays(plan.id).first;
  final lastDates = await sessions.watchLastDayDates(plan.id).first;
  final nextId = nextDayId(days, lastDates);
  return days.where((day) => day.id == nextId).firstOrNull;
}

/// The first time after [now] on the weekday and at the time of [reminder].
tz.TZDateTime nextWeeklyInstance(tz.TZDateTime now, WeeklyReminder reminder) {
  final daysAhead = (reminder.weekday - now.weekday) % DateTime.daysPerWeek;
  tz.TZDateTime at(int days) => tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day + days,
    reminder.hour,
    reminder.minute,
  );
  final sameWeek = at(daysAhead);
  return sameWeek.isAfter(now)
      ? sameWeek
      : at(daysAhead + DateTime.daysPerWeek);
}

/// Shows and removes the weekly notifications. Tests pass a fake.
abstract interface class ReminderScheduler {
  /// Removes the scheduled notifications with [ids].
  Future<void> cancel(Iterable<int> ids);

  /// Repeats [text] every week on the weekday and at the time of [reminder].
  Future<void> scheduleWeekly(WeeklyReminder reminder, ReminderText text);

  /// Asks for the notification permission when it is missing. Returns true
  /// when the notifications can show.
  Future<bool> requestPermission();
}

/// Keeps the scheduled notifications equal to the reminder settings.
class WorkoutReminders {
  /// [l10n] defaults to Italian, the only language of the app, so the
  /// reminders do not need a `BuildContext`.
  WorkoutReminders({
    required this.settings,
    required this.scheduler,
    required this.nextDay,
    AppLocalizations? l10n,
  }) : _l10n = l10n ?? lookupAppLocalizations(const Locale('it'));

  final AppSettings settings;
  final ReminderScheduler scheduler;

  /// The day that the reminder text announces.
  final Future<PlanDay?> Function() nextDay;
  final AppLocalizations _l10n;
  Future<void> _previous = Future.value();

  /// Removes all the reminders, then schedules the chosen days again when
  /// the reminders are on. The body names the next day of the plan at this
  /// moment. The calls run one after the other, so the last settings win.
  Future<void> reschedule() {
    final run = _previous.then((_) => _reschedule());
    // A failed run reports to its caller and does not stop the next run.
    _previous = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _reschedule() async {
    await scheduler.cancel(reminderIds);
    if (!settings.reminders.value) return;
    final text = reminderText(_l10n, await nextDay());
    final days = settings.reminderDays.value;
    for (final reminder in weeklyReminders(days, settings.reminderTime.value)) {
      await scheduler.scheduleWeekly(reminder, text);
    }
  }

  Future<bool> requestPermission() => scheduler.requestPermission();
}

/// A [ReminderScheduler] on the Android notification plugin. On another
/// platform it does nothing.
class DeviceReminderScheduler implements ReminderScheduler {
  DeviceReminderScheduler(this._android);

  /// The channel is separate from the rest alarm: the user can mute the
  /// reminders and keep the rest alarm.
  static const _channelId = 'workout_reminder';

  final AndroidFlutterLocalNotificationsPlugin? _android;

  @override
  Future<void> cancel(Iterable<int> ids) async {
    final android = _android;
    if (android == null) return;
    for (final id in ids) {
      await android.cancel(id: id);
    }
  }

  /// The schedule is inexact: a reminder some minutes late is fine, and an
  /// inexact alarm needs no special permission.
  @override
  Future<void> scheduleWeekly(
    WeeklyReminder reminder,
    ReminderText text,
  ) async {
    final android = _android;
    if (android == null) return;
    final now = tz.TZDateTime.now(tz.local);
    await android.zonedSchedule(
      id: reminder.id,
      title: text.title,
      body: text.body,
      scheduledDate: nextWeeklyInstance(now, reminder),
      notificationDetails: AndroidNotificationDetails(
        _channelId,
        text.channel,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      scheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<bool> requestPermission() => requestNotificationPermission(_android);
}

/// Sets the time zone of the device as `tz.local`, so a weekly reminder
/// keeps its local time across a daylight saving change. On failure the
/// time zone stays UTC and the error goes to the Flutter error log: the
/// app start must not stop for a reminder.
Future<void> initLocalTimeZone() async {
  tz_data.initializeTimeZones();
  try {
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
  } on Exception catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'workout reminders',
      ),
    );
  }
}
