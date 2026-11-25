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

  /// Finishes a top set of 27,5 kg on 1 Nov, 30 kg on 3 Nov and a missed
  /// 30 kg on 8 Nov, then pumps the tab of chest press on 14 Nov.
  Future<void> pumpAfterIncrease(WidgetTester tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(1, [(27.5, 10), (25, 10)]);
      await history.finishChestPress(3, [(30, 10), (27.5, 10)]);
      await history.finishChestPress(8, [(30, 8), (27.5, 10), (27.5, 9)]);
      return history.startChestPress(14);
    });
    await history.pump(tester, ExerciseTrendTab(target!));
  }

  /// Finishes the [workouts] on 8, 10 and 12 Nov, one per day in order,
  /// then pumps the tab of chest press on 14 Nov.
  Future<void> pumpWorkouts(
    WidgetTester tester,
    List<List<(double, int)>> workouts,
  ) async {
    final target = await tester.runAsync(() async {
      for (final (index, sets) in workouts.indexed) {
        await history.finishChestPress(8 + index * 2, sets);
      }
      return history.startChestPress(14);
    });
    await history.pump(tester, ExerciseTrendTab(target!));
  }

  Finder increaseMarker() => find.byWidgetPredicate(
    (widget) =>
        widget is Icon && widget.semanticLabel == 'Aumento della prima serie',
  );

  testWidgets('the advice card says to hold and why', (tester) async {
    await pumpAfterIncrease(tester);

    expect(find.text('Consiglio per oggi'), findsOneWidget);
    expect(
      find.text('Prima serie a 30 kg: punta a 10 ripetizioni (ultima: 8)'),
      findsOneWidget,
    );
    expect(
      find.text('Sali quando la prima serie arriva a 10 ripetizioni.'),
      findsOneWidget,
    );
  });

  testWidgets('the advice card says to go up and why', (tester) async {
    await pumpWorkouts(tester, [
      [(32.5, 10), (30, 8)],
    ]);

    expect(
      find.text('Prima serie: prova 35 kg (la volta scorsa 32,5×10)'),
      findsOneWidget,
    );
    expect(
      find.text(
        'La volta scorsa la prima serie ha fatto 10 ripetizioni a 32,5 kg.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the advice card says to confirm the new weight and why', (
    tester,
  ) async {
    await pumpWorkouts(tester, [
      [(30, 10)],
      [(32.5, 10)],
    ]);

    expect(
      find.text(
        "Prima serie a 32,5 kg: l'hai aumentata l'ultima volta, "
        'confermala prima di salire ancora',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'La volta scorsa sei salito a 32,5 kg con 10 ripetizioni: '
        'confermale prima di aggiungere peso.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the advice card explains a stall', (tester) async {
    await pumpWorkouts(tester, [
      [(30, 8)],
      [(30, 9)],
      [(30, 9)],
    ]);

    expect(
      find.text('La prima serie non arriva a 10 ripetizioni da 3 allenamenti.'),
      findsOneWidget,
    );
  });

  testWidgets('the trend shows the top set weight and its last increase', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    expect(
      find.text('Prima serie a 30 kg dal 3 nov · 2 allenamenti'),
      findsOneWidget,
    );
    expect(
      find.text('Ultimo aumento della prima serie: 3 nov, da 27,5 a 30 kg'),
      findsOneWidget,
    );
  });

  testWidgets('the workout rows show the top set, then the other sets', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    expect(find.text('30×8 → 27,5×10 · 27,5×9'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('dom 8 nov')).dy,
      lessThan(tester.getTopLeft(find.text('dom 1 nov')).dy),
    );
  });

  testWidgets('a workout with one set shows only that set', (tester) async {
    await pumpWorkouts(tester, [
      [(30, 10)],
    ]);

    expect(find.text('30×10'), findsOneWidget);
  });

  testWidgets('only the workout where the top set went up is marked', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    final increaseRow = find.ancestor(
      of: find.text('mar 3 nov'),
      matching: find.byType(ListTile),
    );
    expect(increaseMarker(), findsOneWidget);
    expect(
      find.descendant(of: increaseRow, matching: increaseMarker()),
      findsOneWidget,
    );
  });

  testWidgets('a top set that never went up says since when, with elision', (
    tester,
  ) async {
    await pumpWorkouts(tester, [
      [(30, 10)],
      [(30, 10)],
    ]);

    expect(
      find.text("Prima serie a 30 kg dall'8 nov · 2 allenamenti"),
      findsOneWidget,
    );
    expect(find.text("Prima serie mai aumentata dall'8 nov"), findsOneWidget);
    expect(increaseMarker(), findsNothing);
  });

  testWidgets('Come funziona explains the reverse pyramid with the step', (
    tester,
  ) async {
    await pumpAfterIncrease(tester);

    await tester.scrollUntilVisible(
      find.textContaining('aggiungi 2,5 kg alla prima serie'),
      200,
    );

    expect(find.textContaining('altrimenti scendi di 2,5 kg'), findsOneWidget);
    expect(find.textContaining('non registrarle'), findsOneWidget);
    expect(find.textContaining('10%'), findsNothing);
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
