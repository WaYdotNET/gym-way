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
}
