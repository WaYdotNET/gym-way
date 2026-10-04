import 'dart:convert';
import 'dart:io';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_scope.dart';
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
            leading: const Icon(Icons.download),
            title: Text(context.l10n.backupImport),
            onTap: () => _import(context),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final subject = context.l10n.backupShareSubject;
    final json = await AppScope.of(context).backup.exportJson();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
    final file = File('${dir.path}/gym-way-backup-$stamp.json');
    await file.writeAsString(json);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: subject),
    );
  }

  Future<void> _import(BuildContext context) async {
    final scope = AppScope.of(context);
    final backup = scope.backup;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final answer = await showOkCancelAlertDialog(
      context: context,
      message: l10n.backupImportConfirm,
    );
    if (answer != OkCancelResult.ok) return;
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null) return;
    try {
      final bytes = await picked.xFile.readAsBytes();
      await backup.importJson(utf8.decode(bytes));
    } on Exception catch (e) {
      final message = e is FormatException ? l10n.backupInvalid : e.toString();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupImportFailed(message))),
      );
      return;
    }
    // The imported data replaces the session of a running rest.
    scope.restTimer.skip();
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupImported)));
  }
}
