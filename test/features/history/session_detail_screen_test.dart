import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/features/history/session_detail_screen.dart';
import 'package:intl/intl.dart';

import '../workout/chest_press_history.dart';

void main() {
  late ChestPressHistory history;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
  });

  setUp(() async => history = await ChestPressHistory.create());

  tearDown(() => history.db.close());

  /// Finishes chest press on 2 November at 32,5 kg, then on the November
  /// [day] at 35 kg with a workout of 48 minutes. Returns the id of the
  /// second workout.
  Future<int> finishHeavierChestPress(int day) async {
    await history.finishChestPress(2, [(32.5, 10)]);
    await history.finishChestPress(day, [(35, 10)]);
    final db = history.db;
    final session =
        await (db.select(db.workoutSessions)
              ..where((s) => s.startedAt.equals(DateTime(2026, 11, day, 18))))
            .getSingle();
    await db
        .update(db.workoutSessions)
        .replace(
          session.copyWith(
            finishedAt: Value(
              session.startedAt.add(const Duration(minutes: 48)),
            ),
          ),
        );
    return session.id;
  }

  /// Gives every set of the workout [sessionId] an RPE and a note.
  Future<void> rateSet(int sessionId, {required double rpe, String? note}) {
    final db = history.db;
    return (db.update(db.setLogs)..where(
          (s) => s.sessionExerciseId.isInQuery(
            db.selectOnly(db.sessionExercises)
              ..addColumns([db.sessionExercises.id])
              ..where(db.sessionExercises.sessionId.equals(sessionId)),
          ),
        ))
        .write(SetLogsCompanion(rpe: Value(rpe), note: Value(note)));
  }

  /// Unmounting cancels the drift stream subscriptions before tearDown
  /// closes the database.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the summary card shows the duration of the workout', (
    tester,
  ) async {
    final sessionId = await tester.runAsync(() => finishHeavierChestPress(12));

    await history.pump(tester, SessionDetailScreen(sessionId: sessionId!));

    expect(find.text('Durata 48 min'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the summary card shows a heavier weight as a new record', (
    tester,
  ) async {
    final sessionId = await tester.runAsync(() => finishHeavierChestPress(12));

    await history.pump(tester, SessionDetailScreen(sessionId: sessionId!));

    expect(find.text('Nuovo record: Chest press 35 kg'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the first workout of an exercise shows no record line', (
    tester,
  ) async {
    final sessionId = await tester.runAsync(() async {
      await history.finishChestPress(12, [(35, 10)]);
      return (await history.db.select(history.db.workoutSessions).getSingle())
          .id;
    });

    await history.pump(tester, SessionDetailScreen(sessionId: sessionId!));

    expect(find.textContaining('record'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a set row shows its RPE and its note', (tester) async {
    final sessionId = await tester.runAsync(() async {
      final id = await finishHeavierChestPress(12);
      await rateSet(id, rpe: 8.5, note: 'sedile 4');
      return id;
    });

    await history.pump(tester, SessionDetailScreen(sessionId: sessionId!));

    expect(find.text('10 · RPE 8,5'), findsOneWidget);
    expect(find.text('sedile 4'), findsOneWidget);
    await unmount(tester);
  });
}
