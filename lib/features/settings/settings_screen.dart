import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../l10n/l10n.dart';
import 'backup_screen.dart';
import 'whats_new.dart';

/// Label of each value of [AppSettings.textScales].
List<(double, String)> textScaleOptions(AppLocalizations l10n) => [
  (AppSettings.textScales[0], l10n.settingsTextSizeNormal),
  (AppSettings.textScales[1], l10n.settingsTextSizeLarge),
  (AppSettings.textScales[2], l10n.settingsTextSizeExtraLarge),
];

/// Text size, workout layout, the backup screen and the app version.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          _sectionTitle(context, l10n.settingsTextSize),
          _textScaleChoice(context, settings),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.settingsTextPreview),
          ),
          _sectionTitle(context, l10n.settingsWorkoutLayout),
          _layoutChoice(context, settings),
          _sectionTitle(context, l10n.settingsNotifications),
          _notificationToggles(context, settings),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: Text(l10n.backupTitle),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined),
            title: Text(l10n.whatsNewTitle),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WhatsNewScreen()),
            ),
          ),
          const _VersionLine(),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _textScaleChoice(BuildContext context, AppSettings settings) {
    final options = textScaleOptions(context.l10n);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<double>(
        valueListenable: settings.textScale,
        builder: (context, scale, _) => SegmentedButton<double>(
          showSelectedIcon: false,
          segments: [
            for (final (value, label) in options)
              ButtonSegment(value: value, label: Text(label)),
          ],
          selected: {scale},
          onSelectionChanged: (selected) =>
              settings.setTextScale(selected.single),
        ),
      ),
    );
  }

  Widget _layoutChoice(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<WorkoutLayout>(
        valueListenable: settings.workoutLayout,
        builder: (context, layout, _) => SegmentedButton<WorkoutLayout>(
          segments: [
            ButtonSegment(
              value: WorkoutLayout.cards,
              icon: const Icon(Icons.grid_view),
              label: Text(l10n.settingsLayoutCards),
            ),
            ButtonSegment(
              value: WorkoutLayout.list,
              icon: const Icon(Icons.view_agenda),
              label: Text(l10n.settingsLayoutList),
            ),
          ],
          selected: {layout},
          onSelectionChanged: (selected) =>
              settings.setWorkoutLayout(selected.single),
        ),
      ),
    );
  }

  Widget _notificationToggles(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    return Column(
      children: [
        SwitchListTile(
          title: Text(l10n.settingsAlarmSound),
          subtitle: Text(l10n.settingsAlarmSoundDesc),
          value: settings.alarmSound.value,
          onChanged: (value) => settings.setAlarmSound(value),
        ),
        SwitchListTile(
          title: Text(l10n.settingsAlarmVibration),
          subtitle: Text(l10n.settingsAlarmVibrationDesc),
          value: settings.alarmVibration.value,
          onChanged: (value) => settings.setAlarmVibration(value),
        ),
      ],
    );
  }
}

/// `Versione <version> (build <build>)` from the installed package.
class _VersionLine extends StatefulWidget {
  const _VersionLine();

  @override
  State<_VersionLine> createState() => _VersionLineState();
}

class _VersionLineState extends State<_VersionLine> {
  // Created once, so a rebuild does not restart the lookup.
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        if (info == null) return const SizedBox.shrink();
        return ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(
            context.l10n.settingsVersion(info.version, info.buildNumber),
          ),
        );
      },
    );
  }
}
