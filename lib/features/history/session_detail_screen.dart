import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../exercises/exercise_thumbnail.dart';
import '../workout/set_edit_sheet.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  Widget build(BuildContext context) {
    final sessions = AppScope.of(context).sessions;
    return StreamBuilder<WorkoutSession?>(
      stream: sessions.watchSession(sessionId),
      builder: (context, snapshot) {
        final session = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(session?.dayLabel ?? ''),
            actions: session == null
                ? null
                : [
                    IconButton(
                      tooltip: context.l10n.historyChangeDate,
                      icon: const Icon(Icons.edit_calendar),
                      onPressed: () => _changeDate(context, session),
                    ),
                    IconButton(
                      tooltip: context.l10n.historyDelete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(context),
                    ),
                  ],
          ),
          body: session == null
              ? const SizedBox.shrink()
              : _body(context, session),
        );
      },
    );
  }

  Widget _body(BuildContext context, WorkoutSession session) {
    return StreamBuilder<List<SessionExerciseWithSets>>(
      stream: AppScope.of(context).sessions.watchSessionExercises(sessionId),
      builder: (context, snapshot) {
        final exercises = snapshot.data ?? const [];
        return ListView(
          children: [
            _header(session),
            for (final item in exercises) ..._exerciseSection(context, item),
          ],
        );
      },
    );
  }

  Widget _header(WorkoutSession session) {
    final time = DateFormat('HH:mm');
    final end = session.finishedAt;
    final range = end == null
        ? time.format(session.startedAt)
        : '${time.format(session.startedAt)}–${time.format(end)}';
    return ListTile(
      title: Text(DateFormat('EEE d MMM yyyy').format(session.startedAt)),
      subtitle: Text('$range · ${session.planName}'),
    );
  }

  List<Widget> _exerciseSection(
    BuildContext context,
    SessionExerciseWithSets item,
  ) {
    final t = item.target;
    final target = formatTarget(
      sets: t.targetSets,
      reps: t.targetReps,
      durationSeconds: t.targetDurationSeconds,
    );
    return [
      ListTile(
        leading: ExerciseThumbnail(item.exercise),
        title: Text(item.exercise.name),
        subtitle: Text(
          context.l10n.historyTargetLine(target, formatRest(t.restSeconds)),
        ),
      ),
      if (item.sets.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(context.l10n.historyNotDone),
        )
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: false,
            columns: [
              DataColumn(label: Text(context.l10n.historyColumnSet)),
              DataColumn(label: Text(context.l10n.historyColumnWeight)),
              DataColumn(label: Text(context.l10n.historyColumnReps)),
              DataColumn(label: Text(context.l10n.historyColumnRest)),
            ],
            rows: [
              for (var i = 0; i < item.sets.length; i++)
                _setRow(context, item.sets, i),
            ],
          ),
        ),
    ];
  }

  DataRow _setRow(BuildContext context, List<SetLog> sets, int index) {
    final set = sets[index];
    final rest = index == 0
        ? null
        : set.completedAt.difference(sets[index - 1].completedAt).inSeconds;
    final duration = set.durationSeconds;
    final reps = duration != null
        ? formatTarget(durationSeconds: duration)
        : '${set.reps ?? '—'}';
    // `onSelectChanged` is the tap on a row; the checkbox column is off.
    return DataRow(
      onSelectChanged: (_) => showSetEditSheet(context, set),
      onLongPress: () => showSetEditSheet(context, set),
      cells: [
        DataCell(Text('${set.setNumber}')),
        DataCell(Text(formatWeight(set.weightKg))),
        DataCell(Text(reps)),
        DataCell(Text(formatRest(rest))),
      ],
    );
  }

  /// A workout cannot move to a day that has not come yet.
  Future<void> _changeDate(BuildContext context, WorkoutSession session) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: session.startedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null || !context.mounted) return;
    await AppScope.of(context).sessions.shiftSessionDate(sessionId, picked);
  }

  Future<void> _delete(BuildContext context) async {
    final result = await showOkCancelAlertDialog(
      context: context,
      title: context.l10n.historyDeleteConfirm,
      okLabel: context.l10n.historyDelete,
      cancelLabel: context.l10n.historyCancel,
      isDestructiveAction: true,
    );
    if (result != OkCancelResult.ok || !context.mounted) return;
    final scope = AppScope.of(context);
    Navigator.of(context).pop();
    await scope.sessions.deleteSession(sessionId);
    scope.restTimer.clearSession(sessionId);
  }
}
