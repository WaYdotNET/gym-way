import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/catalog.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/substitution_repository.dart';
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/features/workout/alternatives_sheet.dart';
import 'package:intl/intl.dart';

import 'chest_press_history.dart';

void main() {
  late ChestPressHistory history;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async {
    history = await ChestPressHistory.create();
    await insertCatalog(history.db, await File(catalogAsset).readAsString());
  });

  tearDown(() => history.db.close());

  Future<Exercise> byCatalogId(String id) {
    final query = history.db.select(history.db.exercises)
      ..where((e) => e.catalogId.equals(id));
    return query.getSingle();
  }

  /// Chest press of a new Giorno 1 session on the November [day].
  Future<SessionExerciseWithSets> chestPressOn(int day) async {
    final target = await history.startChestPress(day);
    final rows = await history.sessions
        .watchSessionExercises(target.sessionId)
        .first;
    return rows.first;
  }

  /// Finishes a Giorno 1 session on the November [day] where chest press
  /// gave way to [catalogId], with one set of 40 kg × 10.
  Future<void> finishSwappedSession(int day, String catalogId) async {
    final item = await chestPressOn(day);
    final substitute = await byCatalogId(catalogId);
    await SubstitutionRepository(history.db).replaceSessionExercise(
      sessionExerciseId: item.target.id,
      exerciseId: substitute.id,
    );
    await history.sessions.logSet(
      sessionExerciseId: item.target.id,
      weightKg: 40,
      reps: 10,
    );
    await history.sessions.finishSession(item.target.sessionId);
  }

  /// Opens the sheet of [item] with a button tap.
  Future<void> openSheet(
    WidgetTester tester,
    SessionExerciseWithSets item,
  ) async {
    await history.pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAlternativesSheet(context, item),
          child: const Text('apri'),
        ),
      ),
    );
    await tester.tap(find.text('apri'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the sheet offers do it later and the curated swaps', (
    tester,
  ) async {
    final item = await tester.runAsync(() => chestPressOn(14));

    await openSheet(tester, item!);

    expect(find.text('Alternative a Chest press'), findsOneWidget);
    expect(find.text('Fallo più tardi'), findsOneWidget);
    expect(find.text('Machine Bench Press'), findsOneWidget);
    expect(find.text('Cable Chest Press'), findsOneWidget);
    expect(find.text('Pushups'), findsOneWidget);
    expect(find.text('Scegli dal catalogo'), findsOneWidget);
  });

  testWidgets('each swap shows its equipment', (tester) async {
    final item = await tester.runAsync(() => chestPressOn(14));

    await openSheet(tester, item!);

    final tile = find.widgetWithText(ListTile, 'Cable Chest Press');
    expect(
      find.descendant(of: tile, matching: find.text('Cavi')),
      findsOneWidget,
    );
  });

  testWidgets('the last substitute comes first as Ultima scelta', (
    tester,
  ) async {
    final item = await tester.runAsync(() async {
      await finishSwappedSession(8, 'Pushups');
      return chestPressOn(14);
    });

    await openSheet(tester, item!);

    expect(find.text('Ultima scelta'), findsOneWidget);
    expect(find.text('Pushups'), findsOneWidget);
  });

  testWidgets('a swap shows the last time of the substitute', (tester) async {
    final item = await tester.runAsync(() async {
      await finishSwappedSession(8, 'Cable_Chest_Press');
      return chestPressOn(14);
    });

    await openSheet(tester, item!);

    final tile = find.widgetWithText(ListTile, 'Cable Chest Press');
    expect(
      find.descendant(
        of: tile,
        matching: find.text('Ultima volta (dom 8 nov): 40×10'),
      ),
      findsOneWidget,
    );
  });
}
