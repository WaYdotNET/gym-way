import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/csv_export.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/features/exercises/labels.dart';
import 'package:gym_way/l10n/app_localizations.dart';

const _header =
    'data;ora;allenamento;esercizio;gruppo;serie;peso_kg;ripetizioni;'
    'durata_min;rpe;nota\r\n';

void main() {
  late AppDatabase db;
  late CsvExporter exporter;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final l10n = lookupAppLocalizations(const Locale('it'));
    exporter = CsvExporter(
      db,
      muscleLabel: (muscle) => muscleLabel(l10n, muscle),
    );
  });

  tearDown(() => db.close());

  Future<int> exercise(String name, String? muscle) => db
      .into(db.exercises)
      .insert(
        ExercisesCompanion.insert(name: name, primaryMuscle: Value(muscle)),
      );

  Future<int> session(String day, DateTime start, {DateTime? finished}) => db
      .into(db.workoutSessions)
      .insert(
        WorkoutSessionsCompanion.insert(
          planName: 'Piano',
          dayLabel: day,
          startedAt: start,
          finishedAt: Value(finished),
        ),
      );

  Future<int> sessionExercise(int sessionId, int exerciseId) => db
      .into(db.sessionExercises)
      .insert(
        SessionExercisesCompanion.insert(
          sessionId: sessionId,
          exerciseId: exerciseId,
          position: 0,
        ),
      );

  Future<void> set(
    int sessionExerciseId,
    int number,
    DateTime at, {
    double? kg,
    int? reps,
    int? seconds,
    double? rpe,
    String? note,
  }) => db
      .into(db.setLogs)
      .insert(
        SetLogsCompanion.insert(
          sessionExerciseId: sessionExerciseId,
          setNumber: number,
          completedAt: at,
          weightKg: Value(kg),
          reps: Value(reps),
          durationSeconds: Value(seconds),
          rpe: Value(rpe),
          note: Value(note),
        ),
      );

  test('empty history exports the header only, with BOM', () async {
    final csv = await exporter.exportCsv();

    expect(csv, '\uFEFF$_header');
  });

  test('exports finished sets by date with Italian CSV format', () async {
    final press = await exercise('Panca "piana"; bilanciere', 'chest');
    final plank = await exercise('Plank', null);
    final late = await session(
      'Giorno B',
      DateTime(2026, 11, 3, 18),
      finished: DateTime(2026, 11, 3, 19),
    );
    final early = await session(
      'Giorno A',
      DateTime(2026, 11, 1, 9),
      finished: DateTime(2026, 11, 1, 10),
    );
    final open = await session('Giorno C', DateTime(2026, 11, 5, 9));
    final lateSe = await sessionExercise(late, plank);
    final earlySe = await sessionExercise(early, press);
    final openSe = await sessionExercise(open, press);
    await set(lateSe, 1, DateTime(2026, 11, 3, 18, 10), seconds: 90);
    await set(earlySe, 2, DateTime(2026, 11, 1, 9, 12), kg: 62.5, reps: 8);
    await set(earlySe, 1, DateTime(2026, 11, 1, 9, 5), kg: 60, reps: 10);
    await set(openSe, 1, DateTime(2026, 11, 5, 9, 5), kg: 70, reps: 5);

    final csv = await exporter.exportCsv();

    expect(
      csv,
      '\uFEFF$_header'
      '2026-11-01;09:05;Giorno A;"Panca ""piana""; bilanciere";Petto;1;60;10;;;\r\n'
      '2026-11-01;09:12;Giorno A;"Panca ""piana""; bilanciere";Petto;2;62,5;8;;;\r\n'
      '2026-11-03;18:10;Giorno B;Plank;Altro;1;;;1,5;;\r\n',
    );
  });

  test('exports the RPE with a decimal comma and the note quoted', () async {
    final press = await exercise('Chest press', 'chest');
    final day = await session(
      'Giorno A',
      DateTime(2026, 11, 1, 9),
      finished: DateTime(2026, 11, 1, 10),
    );
    final se = await sessionExercise(day, press);
    await set(
      se,
      1,
      DateTime(2026, 11, 1, 9, 5),
      kg: 30,
      reps: 10,
      rpe: 8.5,
      note: 'sedile 4; "lento"',
    );

    final csv = await exporter.exportCsv();

    expect(
      csv,
      '\uFEFF$_header'
      '2026-11-01;09:05;Giorno A;Chest press;Petto;1;30;10;;8,5;'
      '"sedile 4; ""lento"""\r\n',
    );
  });
}
