import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../data/auto_backup.dart';
import '../../l10n/l10n.dart';
import 'device_jobs.dart';

/// The `Backup automatico` switch and the `Fai backup ora` action with the
/// time of the last backup. Without [DeviceJobs] it shows nothing.
class BackupSettings extends StatelessWidget {
  const BackupSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final jobs = DeviceJobs.maybeOf(context);
    if (jobs == null) return const SizedBox.shrink();
    final settings = AppScope.of(context).settings;
    final l10n = context.l10n;
    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: settings.autoBackup,
          builder: (context, enabled, _) => SwitchListTile(
            secondary: const Icon(Icons.backup_outlined),
            title: Text(l10n.autoBackup),
            subtitle: Text(l10n.autoBackupDesc(backupFolder)),
            value: enabled,
            onChanged: (value) => _setAutoBackup(context, jobs, value),
          ),
        ),
        ValueListenableBuilder<DateTime?>(
          valueListenable: settings.lastBackupAt,
          builder: (context, last, _) => ListTile(
            leading: const Icon(Icons.save_alt),
            title: Text(l10n.autoBackupNow),
            subtitle: Text(_lastBackupText(l10n, last)),
            onTap: () => _backupNow(context, jobs),
          ),
        ),
      ],
    );
  }

  String _lastBackupText(AppLocalizations l10n, DateTime? last) {
    if (last == null) return l10n.autoBackupNever;
    return l10n.autoBackupLast(DateFormat('dd/MM/yyyy HH:mm').format(last));
  }

  /// Turning the switch on writes the first backup at once when it is due,
  /// so the user sees at once whether the folder works.
  Future<void> _setAutoBackup(
    BuildContext context,
    DeviceJobs jobs,
    bool enabled,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await AppScope.of(context).settings.setAutoBackup(enabled);
    try {
      await jobs.autoBackup.runIfDue();
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.autoBackupFailed(error.toString()))),
      );
    }
  }

  Future<void> _backupNow(BuildContext context, DeviceJobs jobs) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await jobs.autoBackup.backupNow();
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.autoBackupFailed(error.toString()))),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.autoBackupSaved(backupFolder))),
    );
  }
}
