import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/auto_backup.dart';
import '../../l10n/l10n.dart';
import '../workout/workout_reminders.dart';

/// Hands the automatic backup and the workout reminders to the settings
/// screen and to the app lifecycle. A host without this widget, as most
/// tests, has neither of them.
class DeviceJobs extends InheritedWidget {
  const DeviceJobs({
    super.key,
    required this.autoBackup,
    required this.reminders,
    required super.child,
  });

  final AutoBackup autoBackup;
  final WorkoutReminders reminders;

  static DeviceJobs? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DeviceJobs>();

  @override
  bool updateShouldNotify(DeviceJobs oldWidget) => false;
}

/// Reschedules the reminders and writes the automatic backup when it is
/// due. The app calls it at start and on resume. A backup failure shows a
/// SnackBar, a reminder failure goes to the Flutter error log. Neither one
/// stops the app.
Future<void> runDeviceJobs(BuildContext context) async {
  final jobs = DeviceJobs.maybeOf(context);
  if (jobs == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  unawaited(_reschedule(jobs.reminders));
  try {
    await jobs.autoBackup.runIfDue();
  } on Object catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.autoBackupFailed(error.toString()))),
    );
  }
}

Future<void> _reschedule(WorkoutReminders reminders) async {
  try {
    await reminders.reschedule();
  } on Object catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'workout reminders',
      ),
    );
  }
}
