import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/stats_repository.dart';
import '../../domain/stats.dart';
import '../../l10n/l10n.dart';
import 'month_calendar.dart';

/// The month calendar of the finished sessions, with the streak of the
/// weeks that reached the weekly target. It opens on the current month and
/// goes back, never past the current month.
///
/// Today comes from the zone clock, so widget tests can fix it.
class ConsistencyCard extends StatefulWidget {
  const ConsistencyCard({super.key, required this.onDayTap});

  /// Called with the local midnight of a tapped day that has sessions.
  final ValueChanged<DateTime> onDayTap;

  @override
  State<ConsistencyCard> createState() => _ConsistencyCardState();
}

class _ConsistencyCardState extends State<ConsistencyCard> {
  late final Stream<List<DateTime>> _sessionDays;
  late final Stream<int> _weeklyTarget;
  late DateTime _month = _monthOf(clock.now());

  @override
  void initState() {
    super.initState();
    final stats = StatsRepository(AppScope.of(context).db);
    _sessionDays = stats.watchFinishedSessionDays();
    _weeklyTarget = stats.watchWeeklyTarget();
  }

  static DateTime _monthOf(DateTime day) => DateTime(day.year, day.month);

  void _showMonth(int offset) =>
      setState(() => _month = DateTime(_month.year, _month.month + offset));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DateTime>>(
      stream: _sessionDays,
      builder: (context, days) => StreamBuilder<int>(
        stream: _weeklyTarget,
        builder: (context, target) => _card(context, days.data, target.data),
      ),
    );
  }

  Widget _card(BuildContext context, List<DateTime>? days, int? target) {
    final today = localDay(clock.now());
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, today),
            MonthCalendar(
              month: _month,
              today: today,
              dayCounts: sessionsPerDay(days ?? const []),
              onDayTap: widget.onDayTap,
            ),
            if (days != null && target != null)
              _streak(
                context,
                weeklyStreak(days, today: today, target: target),
                target,
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, DateTime today) {
    final l10n = context.l10n;
    final isCurrentMonth = !_month.isBefore(_monthOf(today));
    return Row(
      children: [
        Expanded(
          child: Text(
            monthTitle(_month),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: l10n.historyCalendarPreviousMonth,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _showMonth(-1),
        ),
        IconButton(
          tooltip: l10n.historyCalendarNextMonth,
          icon: const Icon(Icons.chevron_right),
          onPressed: isCurrentMonth ? null : () => _showMonth(1),
        ),
      ],
    );
  }

  /// `Settimane di fila: N`, then `Questa settimana: X di Y`.
  Widget _streak(BuildContext context, WeeklyStreak streak, int target) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.historyStreakWeeks(streak.weeks),
            style: textTheme.titleSmall,
          ),
          Text(
            l10n.historyStreakThisWeek(streak.thisWeek, target),
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
