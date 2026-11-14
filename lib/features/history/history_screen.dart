import 'package:flutter/material.dart';
import 'package:grouped_list/sliver_grouped_list.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/stats.dart';
import '../../l10n/l10n.dart';
import 'consistency_card.dart';
import 'month_calendar.dart';
import 'session_detail_screen.dart';

/// The consistency calendar, then the finished sessions by month, newest
/// first.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _scroll = ScrollController();
  final _tileKeys = <int, GlobalKey>{};
  late final Stream<List<SessionSummary>> _sessions;

  /// The list builds its tiles lazily, so a jump of one screen per step
  /// brings the wanted tile into the built range. The limit stops the loop
  /// if the scroll extent keeps changing.
  static const _maxRevealSteps = 100;

  @override
  void initState() {
    super.initState();
    _sessions = AppScope.of(context).sessions.watchFinishedSessions();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _tileKey(int sessionId) =>
      _tileKeys.putIfAbsent(sessionId, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.historyTitle)),
      body: StreamBuilder<List<SessionSummary>>(
        stream: _sessions,
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: ConsistencyCard(onDayTap: (day) => _openDay(day, items)),
              ),
              if (items.isEmpty) _emptyList(context) else _list(items),
            ],
          );
        },
      ),
    );
  }

  Widget _emptyList(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(context.l10n.historyEmpty),
        ),
      ),
    );
  }

  Widget _list(List<SessionSummary> items) {
    return SliverGroupedListView<SessionSummary, DateTime>(
      elements: items,
      groupBy: (item) =>
          DateTime(item.session.startedAt.year, item.session.startedAt.month),
      order: GroupedListOrder.DESC,
      itemComparator: (a, b) =>
          a.session.startedAt.compareTo(b.session.startedAt),
      groupSeparatorBuilder: _monthHeader,
      itemBuilder: _sessionTile,
    );
  }

  Widget _monthHeader(DateTime month) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        monthTitle(month),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _sessionTile(BuildContext context, SessionSummary item) {
    final session = item.session;
    final end = session.finishedAt ?? session.startedAt;
    final minutes = end.difference(session.startedAt).inMinutes;
    final date = DateFormat('EEE d MMM').format(session.startedAt);
    return KeyedSubtree(
      key: _tileKey(session.id),
      child: ListTile(
        title: Text(session.dayLabel),
        subtitle: Text(
          context.l10n.historySessionSubtitle(
            date,
            minutes,
            item.workSetCount,
            formatWeight(item.volumeKg),
          ),
        ),
        onTap: () => _openSession(session.id),
      ),
    );
  }

  void _openSession(int sessionId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionDetailScreen(sessionId: sessionId),
      ),
    );
  }

  /// Opens the only session of [day], or scrolls the list to the newest
  /// session of the day when there are more.
  void _openDay(DateTime day, List<SessionSummary> items) {
    final index = items.indexWhere(
      (item) => localDay(item.session.startedAt) == day,
    );
    if (index < 0) return;
    final isOnlyOfDay =
        index + 1 >= items.length ||
        localDay(items[index + 1].session.startedAt) != day;
    if (isOnlyOfDay) {
      _openSession(items[index].session.id);
    } else {
      _reveal(items, index);
    }
  }

  /// Scrolls until the tile of `items[index]` is built, then brings it to
  /// the top of the list. [items] is newest first, as on screen.
  Future<void> _reveal(List<SessionSummary> items, int index) async {
    final key = _tileKey(items[index].session.id);
    for (var step = 0; step < _maxRevealSteps; step++) {
      final tile = key.currentContext;
      if (tile != null && tile.mounted) {
        await Scrollable.ensureVisible(
          tile,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        return;
      }
      if (!_jumpTowards(items, index)) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
  }

  /// Jumps one screen towards the tile of `items[index]`. False when the
  /// list is already at its end in that direction.
  bool _jumpTowards(List<SessionSummary> items, int index) {
    final firstBuilt = items.indexWhere(
      (item) => _tileKeys[item.session.id]?.currentContext != null,
    );
    final isBelow = firstBuilt < 0 || index > firstBuilt;
    final position = _scroll.position;
    final step = position.viewportDimension;
    final target = (position.pixels + (isBelow ? step : -step)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return false;
    position.jumpTo(target);
    return true;
  }
}
