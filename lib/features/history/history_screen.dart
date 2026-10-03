import 'package:flutter/material.dart';
import 'package:grouped_list/grouped_list.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../l10n/l10n.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import 'session_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sessions = AppScope.of(context).sessions;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.historyTitle)),
      body: StreamBuilder<List<SessionSummary>>(
        stream: sessions.watchFinishedSessions(),
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(child: Text(context.l10n.historyEmpty));
          }
          return GroupedListView<SessionSummary, DateTime>(
            elements: items,
            groupBy: (item) => DateTime(
              item.session.startedAt.year,
              item.session.startedAt.month,
            ),
            order: GroupedListOrder.DESC,
            itemComparator: (a, b) =>
                a.session.startedAt.compareTo(b.session.startedAt),
            groupSeparatorBuilder: _monthHeader,
            itemBuilder: _sessionTile,
          );
        },
      ),
    );
  }

  Widget _monthHeader(DateTime month) {
    final label = DateFormat('MMMM yyyy').format(month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        '${label[0].toUpperCase()}${label.substring(1)}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _sessionTile(BuildContext context, SessionSummary item) {
    final session = item.session;
    final end = session.finishedAt ?? session.startedAt;
    final minutes = end.difference(session.startedAt).inMinutes;
    final date = DateFormat('EEE d MMM').format(session.startedAt);
    return ListTile(
      title: Text(session.dayLabel),
      subtitle: Text(
        context.l10n.historySessionSubtitle(
          date,
          minutes,
          item.workSetCount,
          formatWeight(item.volumeKg),
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SessionDetailScreen(sessionId: session.id),
        ),
      ),
    );
  }
}
