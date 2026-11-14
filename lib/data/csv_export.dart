import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import 'database.dart';

/// Turns a catalog muscle key (or null) into the label written to the CSV.
typedef MuscleLabeler = String Function(String? muscle);

/// Writes the workout history as a CSV file for Italian spreadsheets.
///
/// Excel and Numbers with an Italian locale expect `;` between fields and
/// `,` as decimal mark. The BOM makes Excel read the file as UTF-8.
class CsvExporter {
  CsvExporter(this._db, {required this.muscleLabel});

  final AppDatabase _db;
  final MuscleLabeler muscleLabel;

  static const _bom = '\uFEFF';
  static const _separator = ';';
  static const _lineEnd = '\r\n';
  static const header = [
    'data',
    'ora',
    'allenamento',
    'esercizio',
    'gruppo',
    'serie',
    'peso_kg',
    'ripetizioni',
    'durata_min',
    'rpe',
    'nota',
  ];

  /// One row per logged set of finished sessions, by date then set.
  Future<String> exportCsv() async {
    final rows = await _historyRows();
    final lines = [header, ...rows.map(_rowFields)].map(_line);
    return '$_bom${lines.join()}';
  }

  Future<List<TypedResult>> _historyRows() {
    final query =
        _db.select(_db.setLogs).join([
            innerJoin(
              _db.sessionExercises,
              _db.sessionExercises.id.equalsExp(_db.setLogs.sessionExerciseId),
            ),
            innerJoin(
              _db.workoutSessions,
              _db.workoutSessions.id.equalsExp(_db.sessionExercises.sessionId),
            ),
            innerJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
            ),
          ])
          ..where(_db.workoutSessions.finishedAt.isNotNull())
          ..orderBy([
            OrderingTerm.asc(_db.workoutSessions.startedAt),
            OrderingTerm.asc(_db.sessionExercises.position),
            OrderingTerm.asc(_db.setLogs.setNumber),
            OrderingTerm.asc(_db.setLogs.id),
          ]);
    return query.get();
  }

  List<String> _rowFields(TypedResult row) {
    final set = row.readTable(_db.setLogs);
    final session = row.readTable(_db.workoutSessions);
    final exercise = row.readTable(_db.exercises);
    final duration = set.durationSeconds;
    return [
      DateFormat('yyyy-MM-dd').format(session.startedAt),
      DateFormat('HH:mm').format(set.completedAt),
      session.dayLabel,
      exercise.name,
      muscleLabel(exercise.primaryMuscle),
      '${set.setNumber}',
      _decimal(set.weightKg),
      set.reps?.toString() ?? '',
      duration == null ? '' : _decimal(duration / 60),
      _decimal(set.rpe),
      set.note ?? '',
    ];
  }

  /// Formats [value] with a decimal comma and at most two decimals.
  static String _decimal(double? value) {
    if (value == null) return '';
    final fixed = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return fixed.replaceAll('.', ',');
  }

  static String _line(List<String> fields) =>
      '${fields.map(_quote).join(_separator)}$_lineEnd';

  /// Quotes a field as RFC 4180 asks when it holds a separator, a quote
  /// or a line break.
  static String _quote(String field) {
    final needsQuotes = RegExp('[;"\r\n]').hasMatch(field);
    if (!needsQuotes) return field;
    return '"${field.replaceAll('"', '""')}"';
  }
}
