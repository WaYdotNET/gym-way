import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';

const _changelogAsset = 'CHANGELOG.md';

/// Start of a release heading, for example `## [0.9.0] - 2026-10-04`.
final _releaseHeading = RegExp(r'^## \[', multiLine: true);

/// The release sections of [changelog], without the intro text above the
/// first release heading. Empty when the changelog has no release.
String changelogReleases(String changelog) {
  final first = _releaseHeading.firstMatch(changelog);
  if (first == null) return '';
  return changelog.substring(first.start).trim();
}

/// The notes of [version] in [changelog], without the heading line, up to the
/// next release heading. Null when the changelog has no notes for [version].
String? changelogSection(String changelog, String version) {
  final headingPattern = RegExp(
    '^## \\[${RegExp.escape(version)}\\].*\$',
    multiLine: true,
  );
  final heading = headingPattern.firstMatch(changelog);
  if (heading == null) return null;
  final next = _releaseHeading.allMatches(changelog, heading.end).firstOrNull;
  final notes = changelog.substring(heading.end, next?.start).trim();
  return notes.isEmpty ? null : notes;
}

Future<String> _loadChangelog(AssetBundle bundle) =>
    bundle.loadString(_changelogAsset);

/// Shows the notes of the installed version once, after an update.
///
/// A null last seen version means either a fresh install or an update from a
/// release that did not store it. Only [freshInstall] tells them apart: on a
/// fresh install nothing shows, the installed version only becomes the last
/// seen one.
Future<void> showWhatsNewIfUpdated(
  BuildContext context, {
  required bool freshInstall,
}) async {
  final settings = AppScope.of(context).settings;
  final bundle = DefaultAssetBundle.of(context);
  final version = (await PackageInfo.fromPlatform()).version;
  final lastSeen = settings.lastSeenVersion;
  if (lastSeen == version) return;
  final isUpdate = lastSeen != null || !freshInstall;
  if (isUpdate && context.mounted) {
    await _showReleaseNotes(context, bundle, version);
  }
  await settings.setLastSeenVersion(version);
}

Future<void> _showReleaseNotes(
  BuildContext context,
  AssetBundle bundle,
  String version,
) async {
  final notes = changelogSection(await _loadChangelog(bundle), version);
  if (notes == null || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    ),
    builder: (context) => _releaseSheet(context, version, notes),
  );
}

Widget _releaseSheet(BuildContext context, String version, String notes) {
  return SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.whatsNewSheetTitle(version),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(child: MarkdownBody(data: notes)),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.whatsNewOk),
          ),
        ],
      ),
    ),
  );
}

/// The release notes of every version, newest first, as in `CHANGELOG.md`.
class WhatsNewScreen extends StatefulWidget {
  const WhatsNewScreen({super.key});

  @override
  State<WhatsNewScreen> createState() => _WhatsNewScreenState();
}

class _WhatsNewScreenState extends State<WhatsNewScreen> {
  // Created once, so a rebuild does not load the file again.
  late final Future<String> _changelog = _loadChangelog(
    DefaultAssetBundle.of(context),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.whatsNewTitle)),
      body: FutureBuilder<String>(
        future: _changelog,
        builder: (context, snapshot) {
          final changelog = snapshot.data;
          if (changelog == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Markdown(data: changelogReleases(changelog));
        },
      ),
    );
  }
}
