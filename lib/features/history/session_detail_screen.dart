import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../exercises/exercise_thumbnail.dart';
import '../workout/set_details_sheet.dart';
import '../workout/set_edit_sheet.dart';
import 'workout_summary_card.dart';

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
        final exercises = snapshot.data;
        return ListView(
          children: [
            _header(session),
            if (exercises != null)
              WorkoutSummaryCard(session: session, exercises: exercises),
            for (final item in exercises ?? const <SessionExerciseWithSets>[])
              ..._exerciseSection(context, item),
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
        _setTable(context, item.sets),
    ];
  }

  Widget _setTable(BuildContext context, List<SetLog> sets) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        columns: [
          DataColumn(label: Text(l10n.historyColumnSet)),
          DataColumn(label: Text(l10n.historyColumnWeight)),
          DataColumn(label: Text(l10n.historyColumnReps)),
          DataColumn(label: Text(l10n.historyColumnRest)),
        ],
        rows: [for (var i = 0; i < sets.length; i++) _setRow(context, sets, i)],
      ),
    );
  }

  DataRow _setRow(BuildContext context, List<SetLog> sets, int index) {
    final set = sets[index];
    final rest = index == 0
        ? null
        : set.completedAt.difference(sets[index - 1].completedAt).inSeconds;
    // `onSelectChanged` is the tap on a row; the checkbox column is off.
    return DataRow(
      onSelectChanged: (_) => showSetEditSheet(context, set),
      onLongPress: () => showSetEditSheet(context, set),
      cells: [
        DataCell(Text('${set.setNumber}')),
        DataCell(Text(formatWeight(set.weightKg))),
        DataCell(_RepsCell(set)),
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

/// The reps or the time of a set with its RPE, and its note as a second
/// small line.
class _RepsCell extends StatelessWidget {
  const _RepsCell(this.set);

  /// The table scrolls sideways, so without a width limit a long note
  /// never ellipsizes.
  static const _noteMaxWidth = 160.0;

  final SetLog set;

  @override
  Widget build(BuildContext context) {
    final duration = set.durationSeconds;
    final reps = duration != null
        ? formatTarget(durationSeconds: duration)
        : '${set.reps ?? '—'}';
    final note = set.note;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(withRpe(context.l10n, reps, set)),
        if (note != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _noteMaxWidth),
            child: Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
