import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../domain/format.dart';
import '../../l10n/l10n.dart';
import 'backup_screen.dart';
import 'backup_settings.dart';
import 'device_jobs.dart';
import 'reminder_settings.dart';
import 'whats_new.dart';

/// Label of each value of [AppSettings.textScales].
List<(double, String)> textScaleOptions(AppLocalizations l10n) => [
  (AppSettings.textScales[0], l10n.settingsTextSizeNormal),
  (AppSettings.textScales[1], l10n.settingsTextSizeLarge),
  (AppSettings.textScales[2], l10n.settingsTextSizeExtraLarge),
];

/// Four sections: display (text size, layout, theme), notifications,
/// workout reminders and data (backup, what's new, version). The reminders
/// and the automatic backup show only below [DeviceJobs].
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _sectionTitle(context, l10n.settingsDisplay),
          _fieldLabel(context, l10n.settingsTextSize),
          _textScaleChoice(context, settings),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.settingsTextPreview),
          ),
          _fieldLabel(context, l10n.settingsWorkoutLayout),
          _layoutChoice(context, settings),
          _fieldLabel(context, l10n.settingsTheme),
          _themeChoice(context, settings),
          _fieldLabel(context, l10n.settingsBodyFigure),
          _bodyFigureChoice(context, settings),
          _fieldLabel(context, l10n.settingsWeightStep),
          _weightStepChoice(settings),
          const Divider(height: 32),
          _sectionTitle(context, l10n.settingsNotifications),
          _notificationToggles(context, settings),
          if (DeviceJobs.maybeOf(context) != null) ...[
            const Divider(height: 32),
            _sectionTitle(context, l10n.settingsReminders),
            const ReminderSettings(),
          ],
          const Divider(height: 32),
          _sectionTitle(context, l10n.settingsData),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: Text(l10n.backupTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
            ),
          ),
          const BackupSettings(),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined),
            title: Text(l10n.whatsNewTitle),
            trailing: const Icon(Icons.chevron_right),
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Text(title, style: Theme.of(context).textTheme.bodyMedium),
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

  /// The steps in kg, it-IT formatted: `1`, `1,25`, `2,5`, `5`.
  Widget _weightStepChoice(AppSettings settings) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<double>(
        valueListenable: settings.weightStep,
        builder: (context, step, _) => SegmentedButton<double>(
          showSelectedIcon: false,
          segments: [
            for (final value in AppSettings.weightSteps)
              ButtonSegment(value: value, label: Text(formatNumber(value))),
          ],
          selected: {step},
          onSelectionChanged: (selected) =>
              settings.setWeightStep(selected.single),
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
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: WorkoutLayout.list,
              icon: const Icon(Icons.view_agenda),
              label: Text(l10n.settingsLayoutList),
            ),
            ButtonSegment(
              value: WorkoutLayout.cards,
              icon: const Icon(Icons.grid_view),
              label: Text(l10n.settingsLayoutCards),
            ),
          ],
          selected: {layout},
          onSelectionChanged: (selected) =>
              settings.setWorkoutLayout(selected.single),
        ),
      ),
    );
  }

  Widget _themeChoice(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: settings.themeMode,
        builder: (context, mode, _) => SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: ThemeMode.system,
              icon: const Icon(Icons.brightness_auto),
              label: Text(l10n.settingsThemeSystem),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              icon: const Icon(Icons.light_mode_outlined),
              label: Text(l10n.settingsThemeLight),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: const Icon(Icons.dark_mode_outlined),
              label: Text(l10n.settingsThemeDark),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selected) =>
              settings.setThemeMode(selected.single),
        ),
      ),
    );
  }

  Widget _bodyFigureChoice(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<BodyFigure>(
        valueListenable: settings.bodyFigure,
        builder: (context, figure, _) => SegmentedButton<BodyFigure>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: BodyFigure.male,
              icon: const Icon(Icons.man),
              label: Text(l10n.settingsBodyFigureMale),
            ),
            ButtonSegment(
              value: BodyFigure.female,
              icon: const Icon(Icons.woman),
              label: Text(l10n.settingsBodyFigureFemale),
            ),
          ],
          selected: {figure},
          onSelectionChanged: (selected) =>
              settings.setBodyFigure(selected.single),
        ),
      ),
    );
  }

  Widget _notificationToggles(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    return Column(
      children: [
        _switchTile(
          notifier: settings.alarmSound,
          icon: Icons.notifications_outlined,
          title: l10n.settingsAlarmSound,
          subtitle: l10n.settingsAlarmSoundDesc,
          onChanged: settings.setAlarmSound,
        ),
        _switchTile(
          notifier: settings.alarmVibration,
          icon: Icons.vibration,
          title: l10n.settingsAlarmVibration,
          subtitle: l10n.settingsAlarmVibrationDesc,
          onChanged: settings.setAlarmVibration,
        ),
      ],
    );
  }

  Widget _switchTile({
    required ValueNotifier<bool> notifier,
    required IconData icon,
    required String title,
    required String subtitle,
    required ValueChanged<bool> onChanged,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, value, _) => SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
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
