import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/stats.dart';
import '../../l10n/l10n.dart';

/// `Novembre 2026` for any day of November 2026.
String monthTitle(DateTime month) =>
    _capitalized(DateFormat('MMMM yyyy').format(month));

String _capitalized(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

/// One month page, Monday first. A day with sessions is filled and has a
/// dot, today has an outline. Only the days with sessions react to a tap.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.dayCounts,
    required this.onDayTap,
  });

  /// Any day of the month to show.
  final DateTime month;

  /// Local midnight of the current day.
  final DateTime today;

  /// Sessions on each local day, keyed by local midnight.
  final Map<DateTime, int> dayCounts;

  /// Called with the local midnight of a tapped day that has sessions.
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final days = monthGrid(month);
    return Column(
      children: [
        _weekdayRow(context, days.take(DateTime.daysPerWeek)),
        for (var i = 0; i < days.length; i += DateTime.daysPerWeek)
          Row(
            children: [
              for (final day in days.skip(i).take(DateTime.daysPerWeek))
                Expanded(child: _cell(day)),
            ],
          ),
      ],
    );
  }

  /// `L M M G V S D`. The day labels already say the weekday, so a screen
  /// reader skips this row.
  Widget _weekdayRow(BuildContext context, Iterable<DateTime> week) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return ExcludeSemantics(
      child: Row(
        children: [
          for (final day in week)
            Expanded(
              child: Text(
                DateFormat('EEEEE').format(day).toUpperCase(),
                textAlign: TextAlign.center,
                style: style,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(DateTime day) {
    if (day.month != month.month) return const SizedBox(height: _cellHeight);
    return _DayCell(
      day: day,
      sessions: dayCounts[day] ?? 0,
      isToday: day == today,
      isFuture: day.isAfter(today),
      onTap: () => onDayTap(day),
    );
  }
}

const _cellHeight = 44.0;
const _circleSize = 40.0;
const _dotSize = 4.0;

/// One day of [MonthCalendar], read by a screen reader as
/// `Lunedì 10 novembre: 1 allenamento`.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.sessions,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime day;
  final int sessions;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  bool get _hasSessions => sessions > 0;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.historyCalendarDay(
      _capitalized(DateFormat('EEEE d MMMM').format(day)),
      sessions,
    );
    return Semantics(
      label: label,
      button: _hasSessions,
      onTap: _hasSessions ? onTap : null,
      excludeSemantics: true,
      child: SizedBox(
        height: _cellHeight,
        child: Center(
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _hasSessions ? onTap : null,
            child: _circle(Theme.of(context).colorScheme),
          ),
        ),
      ),
    );
  }

  Widget _circle(ColorScheme colors) {
    final foreground = _hasSessions
        ? colors.onPrimaryContainer
        : colors.onSurface.withValues(alpha: isFuture ? 0.38 : 1);
    return Container(
      width: _circleSize,
      height: _circleSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _hasSessions ? colors.primaryContainer : null,
        border: isToday ? Border.all(color: colors.primary, width: 2) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${day.day}', style: TextStyle(color: foreground)),
          _dot(_hasSessions ? foreground : Colors.transparent),
        ],
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: _dotSize,
    height: _dotSize,
    margin: const EdgeInsets.only(top: 2),
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}
