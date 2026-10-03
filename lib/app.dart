import 'package:flutter/material.dart';
import 'package:form_builder_validators/form_builder_validators.dart';

import 'features/history/history_screen.dart';
import 'features/progress/progress_screen.dart';
import 'features/workout/workout_home_screen.dart';
import 'l10n/l10n.dart';

class GymWayApp extends StatelessWidget {
  const GymWayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepOrange,
        brightness: Brightness.dark,
      ),
      // The first supported locale is the fallback when the device language
      // has no translation, so Italian stays the default.
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        FormBuilderLocalizations.delegate,
      ],
      home: const HomeShell(),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Allenamento',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Storico'),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            label: 'Progressi',
          ),
        ],
      ),
    );
  }
}
