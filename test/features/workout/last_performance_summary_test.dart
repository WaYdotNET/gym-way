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

  testWidgets('the summary shows only the sets of the last time', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(3, [(30, 10), (27.5, 10)]);
      await history.finishChestPress(8, [(32.5, 8), (30, 10), (30, 9)]);
      return history.startChestPress(14);
    });

    await history.pump(tester, LastPerformanceSummary(target!));

    final lines = tester.widgetList<Text>(
      find.descendant(
        of: find.byType(LastPerformanceSummary),
        matching: find.byType(Text),
      ),
    );
    expect(lines.map((text) => text.data), [
      'Ultima volta (dom 8 nov): 32,5×8 · 30×10 · 30×9',
    ]);
  });

  testWidgets('a missed top set says to hold the weight', (tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(8, [(32.5, 8), (30, 10), (30, 9)]);
      return history.startChestPress(14);
    });

    await history.pump(tester, WeightAdviceBanner(target!));

    expect(
      find.text('Prima serie a 32,5 kg: punta a 10 ripetizioni (ultima: 8)'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
  });

  testWidgets('a top set that reached the reps says to try the next weight', (
    tester,
  ) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(8, [(32.5, 10), (30, 8), (27.5, 8)]);
      return history.startChestPress(14);
    });

    await history.pump(tester, WeightAdviceBanner(target!));

    expect(
      find.text('Prima serie: prova 35 kg (la volta scorsa 32,5×10)'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
  });

  testWidgets('a stalled top set says to keep the weight', (tester) async {
    final target = await tester.runAsync(() async {
      await history.finishChestPress(1, [(30, 8), (27.5, 10)]);
      await history.finishChestPress(3, [(30, 9), (27.5, 10)]);
      await history.finishChestPress(5, [(30, 9), (27.5, 9)]);
      return history.startChestPress(8);
    });

    await history.pump(tester, WeightAdviceBanner(target!));

    expect(
      find.text(
        'Prima serie ferma a 30 kg da 3 allenamenti: '
        'tieni il peso, cura recupero e tecnica',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
  });

  testWidgets('without history there is no advice', (tester) async {
    final target = await tester.runAsync(() => history.startChestPress(14));

    await history.pump(tester, WeightAdviceBanner(target!));

    expect(find.byType(Icon), findsNothing);
    expect(find.byType(Text), findsNothing);
  });
}
