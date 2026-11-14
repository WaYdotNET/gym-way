import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/features/workout/exercise_focus_view.dart';
import 'package:gym_way/features/workout/session_exercise_parts.dart';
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

  /// Logs one 30x10 set of chest press, with [rpe] and [note], and returns
  /// the exercise with that set.
  Future<SessionExerciseWithSets> logChestPress({
    double? rpe,
    String? note,
  }) async {
    final target = await history.startChestPress(14);
    final id = await history.sessions.logSet(
      sessionExerciseId: target.id,
      weightKg: 30,
      reps: 10,
    );
    final set = await history.sessions.getSet(id);
    await history.sessions.updateSet(
      set.copyWith(rpe: Value(rpe), note: Value(note)),
    );
    final items = await history.sessions
        .watchSessionExercises(target.sessionId)
        .first;
    return items.first;
  }

  /// Lets drift finish its real async work and the sheets open or close.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Opens the RPE and note sheet from the actions of the logged set.
  Future<void> openDetails(WidgetTester tester) async {
    await tester.tap(find.byType(SetLogTile));
    await settle(tester);
    await tester.tap(find.text('RPE e nota'));
    await settle(tester);
  }

  Future<SetLog> storedSet(WidgetTester tester, SetLog set) async =>
      (await tester.runAsync(() => history.sessions.getSet(set.id)))!;

  testWidgets('the sheet saves RPE 8,5 and a note', (tester) async {
    final item = (await tester.runAsync(logChestPress))!;
    await history.pump(tester, SetLogTile(item.sets.single));
    await openDetails(tester);

    await tester.tap(find.text('8,5'));
    await tester.enterText(find.byType(TextField), 'sedile 4');
    await tester.tap(find.text('Salva'));
    await settle(tester);

    final stored = await storedSet(tester, item.sets.single);
    expect((stored.rpe, stored.note), (8.5, 'sedile 4'));
  });

  testWidgets('Nessuno and an empty note clear the RPE and the note', (
    tester,
  ) async {
    final item = (await tester.runAsync(
      () => logChestPress(rpe: 8.5, note: 'sedile 4'),
    ))!;
    await history.pump(tester, SetLogTile(item.sets.single));
    await openDetails(tester);

    await tester.tap(find.text('Nessuno'));
    await tester.enterText(find.byType(TextField), '  ');
    await tester.tap(find.text('Salva'));
    await settle(tester);

    final stored = await storedSet(tester, item.sets.single);
    expect((stored.rpe, stored.note), (null, null));
  });

  testWidgets('the sheet explains the RPE scale', (tester) async {
    final item = (await tester.runAsync(logChestPress))!;
    await history.pump(tester, SetLogTile(item.sets.single));

    await openDetails(tester);

    expect(
      find.text('10 = nessuna ripetizione in più possibile, 8 = ancora 2'),
      findsOneWidget,
    );
  });

  testWidgets('a logged set tile shows the RPE and the note', (tester) async {
    final item = (await tester.runAsync(
      () => logChestPress(rpe: 8.5, note: 'sedile 4'),
    ))!;

    await history.pump(tester, SetLogTile(item.sets.single));

    expect(find.text('1 · 30 kg × 10 · RPE 8,5'), findsOneWidget);
    expect(find.text('sedile 4'), findsOneWidget);
  });

  testWidgets('a set without RPE shows weight and reps only', (tester) async {
    final item = (await tester.runAsync(logChestPress))!;

    await history.pump(tester, SetLogTile(item.sets.single));

    expect(find.text('1 · 30 kg × 10'), findsOneWidget);
    expect(find.textContaining('RPE'), findsNothing);
  });

  testWidgets('a set row of the focus page shows the RPE and the note', (
    tester,
  ) async {
    final item = (await tester.runAsync(
      () => logChestPress(rpe: 8.5, note: 'sedile 4'),
    ))!;

    await history.pump(
      tester,
      ExerciseFocusPage(item: item, position: '1/9', panel: const SizedBox()),
    );

    expect(find.text('30 kg × 10 · RPE 8,5'), findsOneWidget);
    expect(find.text('sedile 4'), findsOneWidget);
  });
}
