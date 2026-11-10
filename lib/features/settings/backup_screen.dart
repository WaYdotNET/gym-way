import 'dart:convert';
import 'dart:io';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_scope.dart';
import '../../data/backup_service.dart';
import '../../data/csv_export.dart';
import '../exercises/labels.dart';
import '../../l10n/l10n.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.backupTitle)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: Text(context.l10n.backupExport),
            onTap: () => _export(context),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: Text(context.l10n.backupExportCsv),
            subtitle: Text(context.l10n.backupExportCsvSubtitle),
            onTap: () => _exportCsv(context),
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: Text(context.l10n.backupImport),
            onTap: () => _import(context),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final backup = AppScope.of(context).backup;
    try {
      await _share(backup, subject: l10n.backupShareSubject);
    } on Object catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExportFailed(e.toString()))),
      );
    }
  }

  Future<void> _share(BackupService backup, {required String subject}) async {
    final json = await backup.exportJson();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
    final file = File('${dir.path}/gym-way-backup-$stamp.json');
    await file.writeAsString(json);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: subject),
    );
  }

  /// Writes the set history as CSV to the temp dir and shares it.
  Future<void> _exportCsv(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final exporter = CsvExporter(
      AppScope.of(context).db,
      muscleLabel: (muscle) => muscleLabel(l10n, muscle),
    );
    try {
      final csv = await exporter.exportCsv();
      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
      final file = File('${dir.path}/gym-way-storico-$stamp.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: l10n.backupCsvShareSubject,
        ),
      );
    } on Object catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExportFailed(e.toString()))),
      );
    }
  }

  /// Picks a backup file, shows what it holds against the current data,
  /// and replaces the data only after the user confirms.
  Future<void> _import(BuildContext context) async {
    final scope = AppScope.of(context);
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null || !context.mounted) return;
    final json = await _guard(context, () async {
      return utf8.decode(await picked.xFile.readAsBytes());
    });
    if (json == null || !context.mounted) return;
    final preview = await _guard(context, () => scope.backup.preview(json));
    if (preview == null || !context.mounted) return;
    if (!await _confirmReplace(context, preview)) return;
    if (!context.mounted) return;
    final imported = await _guard(context, () async {
      await scope.backup.importJson(json);
      return true;
    });
    if (imported == null || !context.mounted) return;
    // The imported data replaces the session of a running rest.
    scope.restTimer.skip();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.backupImported)));
  }

  Future<bool> _confirmReplace(
    BuildContext context,
    BackupPreview preview,
  ) async {
    final sessions = AppScope.of(context).sessions;
    final current = (await sessions.watchFinishedSessions().first).length;
    if (!context.mounted) return false;
    final answer = await showOkCancelAlertDialog(
      context: context,
      message: context.l10n.backupImportPreview(
        DateFormat('dd/MM/yyyy').format(preview.exportedAt),
        preview.sessionCount,
        current,
      ),
    );
    return answer == OkCancelResult.ok;
  }

  /// Runs [step] and returns its result, or shows the import failure and
  /// returns null.
  Future<T?> _guard<T>(BuildContext context, Future<T> Function() step) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      return await step();
    } on Object catch (e) {
      final message = e is FormatException ? l10n.backupInvalid : e.toString();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupImportFailed(message))),
      );
      return null;
    }
  }
}
