import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../l10n/l10n.dart';
import '../workout/workout_reminders.dart';
import 'device_jobs.dart';

/// The short name of each weekday, Monday first: `lun`, `mar`, … `dom`.
/// 1 January 2024 is a Monday.
List<(int, String)> weekdayLabels() => [
  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
    (day, DateFormat.E().format(DateTime(2024, 1, day))),
];

/// The reminder switch, one chip per weekday and the time of the reminders.
/// Every change reschedules the notifications. Without [DeviceJobs] it
/// shows nothing.
class ReminderSettings extends StatelessWidget {
  const ReminderSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final reminders = DeviceJobs.maybeOf(context)?.reminders;
    if (reminders == null) return const SizedBox.shrink();
    final settings = AppScope.of(context).settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _switch(context, settings, reminders),
        _dayChips(settings, reminders),
        _timeTile(context, settings, reminders),
      ],
    );
  }

  Widget _switch(
    BuildContext context,
    AppSettings settings,
    WorkoutReminders reminders,
  ) {
    final l10n = context.l10n;
    return ValueListenableBuilder<bool>(
      valueListenable: settings.reminders,
      builder: (context, enabled, _) => SwitchListTile(
        secondary: const Icon(Icons.alarm),
        title: Text(l10n.reminderSwitch),
        subtitle: Text(l10n.reminderSwitchDesc),
        value: enabled,
        onChanged: (value) => _setEnabled(context, reminders, value),
      ),
    );
  }

  /// Turning the reminders on asks for the notification permission. When
  /// the user refuses, the switch stays off.
  Future<void> _setEnabled(
    BuildContext context,
    WorkoutReminders reminders,
    bool enabled,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (enabled && !await reminders.requestPermission()) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.reminderPermissionDenied)),
      );
      return;
    }
    await reminders.settings.setReminders(enabled);
    await _reschedule(messenger, l10n, reminders);
  }

  Widget _dayChips(AppSettings settings, WorkoutReminders reminders) {
    return ValueListenableBuilder<Set<int>>(
      valueListenable: settings.reminderDays,
      builder: (context, days, _) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (day, label) in weekdayLabels())
              FilterChip(
                label: Text(label),
                selected: days.contains(day),
                onSelected: (selected) =>
                    _toggleDay(context, reminders, day, selected),
              ),
          ],
        ),
      ),
    );
  }

  /// The last chosen day stays: a reminder without days would never show.
  Future<void> _toggleDay(
    BuildContext context,
    WorkoutReminders reminders,
    int day,
    bool selected,
  ) async {
    final settings = reminders.settings;
    final days = {...settings.reminderDays.value};
    if (!selected && days.length == 1) return;
    if (selected) {
      days.add(day);
    } else {
      days.remove(day);
    }
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await settings.setReminderDays(days);
    await _reschedule(messenger, l10n, reminders);
  }

  Widget _timeTile(
    BuildContext context,
    AppSettings settings,
    WorkoutReminders reminders,
  ) {
    return ValueListenableBuilder<TimeOfDay>(
      valueListenable: settings.reminderTime,
      builder: (context, time, _) => ListTile(
        leading: const Icon(Icons.schedule),
        title: Text(context.l10n.reminderTime),
        trailing: Text(
          time.format(context),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        onTap: () => _pickTime(context, reminders, time),
      ),
    );
  }

  Future<void> _pickTime(
    BuildContext context,
    WorkoutReminders reminders,
    TimeOfDay current,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null) return;
    await reminders.settings.setReminderTime(picked);
    await _reschedule(messenger, l10n, reminders);
  }

  Future<void> _reschedule(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    WorkoutReminders reminders,
  ) async {
    try {
      await reminders.reschedule();
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.reminderScheduleFailed(error.toString()))),
      );
    }
  }
}
