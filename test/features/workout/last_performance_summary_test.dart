import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/last_performance_summary.dart';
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

  /// The text lines of the summary, top to bottom.
  List<String?> summaryLines(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byType(LastPerformanceSummary),
          matching: find.byType(Text),
        ),
      )
      .map((text) => text.data)
      .toList();

  testWidgets('a missed target shows the last time and says to hold', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(1, 27.5, [10, 10, 10, 10]);
      await history.finishChestPress(3, 30, [10, 10, 10, 10]);
      await history.finishChestPress(8, 30, [10, 9, 8, 8]);
      return history.startChestPress(14);
    });

    await history.pump(tester, LastPerformanceSummary(target!));

    expect(summaryLines(tester), [
      'Ultima volta (dom 8 nov): 30×10 · 30×9 · 30×8 · 30×8',
      'Resta a 30 kg finché non completi 4×10',
    ]);
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
  });

  testWidgets('a reached target says to go up by the weight step', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(3, 30, [10, 10, 10, 10]);
      await history.finishChestPress(8, 30, [10, 10, 10, 10]);
      return history.startChestPress(14);
    });

    await history.pump(tester, LastPerformanceSummary(target!));

    expect(
      find.text('Oggi sali a 32,5 kg: la volta scorsa hai completato 4×10'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
  });

  testWidgets('a plateau says to go down and climb again', (tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(1, 30, [10, 9, 8, 8]);
      await history.finishChestPress(3, 30, [10, 9, 9, 8]);
      await history.finishChestPress(5, 30, [10, 10, 9, 8]);
      return history.startChestPress(8);
    });

    await history.pump(tester, LastPerformanceSummary(target!));

    expect(
      find.text('Fermo a 30 kg da 3 allenamenti: prova 27,5 kg e risali'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.trending_down), findsOneWidget);
  });
}
