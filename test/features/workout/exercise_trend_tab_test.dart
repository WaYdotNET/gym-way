import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/exercise_trend_tab.dart';
import 'package:intl/intl.dart';

import 'chest_press_history.dart';

void main() {
  late ChestPressHistory history;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async => history = await ChestPressHistory.create());

  tearDown(() => history.db.close());

  /// Finishes 27,5 kg on 1 Nov, 30 kg on 3 Nov and a missed 30 kg on
  /// 8 Nov, then pumps the tab of chest press on 14 Nov.
  Future<void> pumpAfterIncrease(WidgetTester tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(1, 27.5, [10, 10, 10, 10]);
      await history.finishChestPress(3, 30, [10, 10, 10, 10]);
      await history.finishChestPress(8, 30, [10, 9, 8, 8]);
      return history.startChestPress(14);
    });
    await history.pump(tester, ExerciseTrendTab(target!));
  }

  Finder increaseMarker() => find.byWidgetPredicate(
    (widget) => widget is Icon && widget.semanticLabel == 'Aumento',
  );

  testWidgets('the advice card says to hold and shows the last reps', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    expect(find.text('Consiglio per oggi'), findsOneWidget);
    expect(find.text('Resta a 30 kg finché non completi 4×10'), findsOneWidget);
    expect(find.text('La volta scorsa: 10 · 9 · 8 · 8'), findsOneWidget);
  });

  testWidgets('the trend shows the current weight and the last increase', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    expect(
      find.text('Peso attuale 30 kg dal 3 nov · 2 allenamenti'),
      findsOneWidget,
    );
    expect(find.text('Ultimo aumento: 3 nov, da 27,5 a 30 kg'), findsOneWidget);
  });

  testWidgets('the workout list is newest first with the increase marked', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    final increaseRow = find.ancestor(
      of: find.text('mar 3 nov · 30 kg'),
      matching: find.byType(ListTile),
    );
    expect(
      tester.getTopLeft(find.text('dom 8 nov · 30 kg')).dy,
      lessThan(tester.getTopLeft(find.text('dom 1 nov · 27,5 kg')).dy),
    );
    expect(increaseMarker(), findsOneWidget);
    expect(
      find.descendant(of: increaseRow, matching: increaseMarker()),
      findsOneWidget,
    );
  });

  testWidgets('Come funziona uses the weight step of the settings', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    await tester.scrollUntilVisible(
      find.textContaining('la volta dopo aggiungi 2,5 kg'),
      200,
    );

    expect(find.text('Come funziona'), findsOneWidget);
  });

  testWidgets('a weight that never went up says since when', (tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(3, 30, [10, 10, 10, 10]);
      await history.finishChestPress(8, 30, [10, 10, 10, 10]);
      return history.startChestPress(14);
    });

    await history.pump(tester, ExerciseTrendTab(target!));

    expect(find.text('Mai aumentato dal 3 nov'), findsOneWidget);
    expect(increaseMarker(), findsNothing);
  });

  testWidgets('without a finished workout it shows only the guidelines', (
    tester,
  ) async {
    final target = await tester.runAsync(() => history.startChestPress(14));

    await history.pump(tester, ExerciseTrendTab(target!));

    expect(
      find.text('Ancora nessun allenamento con peso per questo esercizio'),
      findsOneWidget,
    );
    expect(find.text('Come funziona'), findsOneWidget);
    expect(find.text('Consiglio per oggi'), findsNothing);
  });
}
