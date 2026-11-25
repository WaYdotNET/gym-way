import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/exercises/exercise_library_screen.dart';
import 'package:intl/intl.dart';

import '../workout/chest_press_history.dart';

void main() {
  late ChestPressHistory app;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    app = await ChestPressHistory.create();
  });

  tearDown(() => app.db.close());

  /// Lets drift answer its queries and the dialogs finish their animation.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Opens the library and searches `press`, so Leg Press is on screen.
  Future<void> openLibrary(WidgetTester tester) async {
    await app.pump(tester, const ExerciseLibraryScreen());
    await tester.enterText(find.byType(TextField).first, 'press');
    await settle(tester);
  }

  /// Opens the rename dialog of Leg Press and confirms [name].
  Future<void> rename(WidgetTester tester, String name) async {
    await tapAndSettle(tester, find.text('Leg Press'));
    await tapAndSettle(tester, find.text('Rinomina'));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      name,
    );
    await tapAndSettle(tester, find.text('OK'));
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  testWidgets('the rename action shows the new name in the library', (
    tester,
  ) async {
    await openLibrary(tester);

    await rename(tester, 'Pressa 45°');

    expect(find.text('Pressa 45°'), findsOneWidget);
    expect(find.text('Leg Press'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a name of another exercise keeps the old name', (tester) async {
    await openLibrary(tester);

    await rename(tester, 'Chest press');

    expect(
      find.text('Esiste già un esercizio con questo nome'),
      findsOneWidget,
    );
    expect(find.text('Leg Press'), findsOneWidget);
    expect(find.text('Chest press'), findsOneWidget);
    await unmount(tester);
  });
}
