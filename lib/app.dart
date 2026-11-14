import 'package:flutter/material.dart';
import 'package:form_builder_validators/form_builder_validators.dart';

import 'app_scope.dart';
import 'data/database.dart';
import 'features/history/history_screen.dart';
import 'features/progress/progress_screen.dart';
import 'features/settings/device_jobs.dart';
import 'features/settings/whats_new.dart';
import 'features/workout/open_workout.dart';
import 'features/workout/workout_home_screen.dart';
import 'l10n/l10n.dart';
import 'theme/app_theme.dart';

class GymWayApp extends StatelessWidget {
  const GymWayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppScope.of(context).settings.themeMode,
      builder: (context, mode, _) => MaterialApp(
        onGenerateTitle: (context) => context.l10n.appTitle,
        theme: AppTheme.lightTheme(null),
        darkTheme: AppTheme.darkTheme(null),
        themeMode: mode,
        // The first supported locale is the fallback when the device language
        // has no translation, so Italian stays the default.
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          FormBuilderLocalizations.delegate,
        ],
        builder: (context, child) => ValueListenableBuilder<double>(
          valueListenable: AppScope.of(context).settings.textScale,
          builder: (context, scale, _) => _scaledText(context, scale, child!),
        ),
        home: const HomeShell(),
      ),
    );
  }

  /// The chosen size multiplies the system text size, so the accessibility
  /// setting of the phone still applies.
  Widget _scaledText(BuildContext context, double scale, Widget child) {
    final media = MediaQuery.of(context);
    final systemFactor = media.textScaler.scale(1);
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(systemFactor * scale)),
      child: child,
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late final Stream<WorkoutSession?> _open = AppScope.of(context).sessions
      .watchOpenSession();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _closeStaleSessions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      runDeviceJobs(context);
      showWhatsNewIfUpdated(
        context,
        freshInstall: AppScope.of(context).freshInstall,
      );
    });
  }

  void _onResume() {
    AppScope.of(context).restTimer.resync();
    _closeStaleSessions();
    runDeviceJobs(context);
  }

  /// Closes the workouts the user forgot to finish, and their rest.
  Future<void> _closeStaleSessions() async {
    final scope = AppScope.of(context);
    final closed = await scope.sessions.closeStaleSessions();
    closed.forEach(scope.restTimer.clearSession);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          WorkoutHomeScreen(),
          HistoryScreen(),
          ProgressScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StreamBuilder<WorkoutSession?>(
            stream: _open,
            builder: (context, open) => open.data == null
                ? const SizedBox.shrink()
                : OpenWorkoutBar(session: open.data!),
          ),
          _navigationBar(),
        ],
      ),
    );
  }

  Widget _navigationBar() {
    return NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.fitness_center),
          label: 'Allenamento',
        ),
        NavigationDestination(icon: Icon(Icons.history), label: 'Storico'),
        NavigationDestination(icon: Icon(Icons.show_chart), label: 'Progressi'),
      ],
    );
  }
}
