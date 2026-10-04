import '../data/database.dart';

/// The id of the day to do next: the day after the most recently done day
/// in `position` order, wrapping around; the first day when no day was done.
///
/// [lastDates] maps plan day id to the start of its latest finished
/// session. Returns null when [days] is empty.
int? nextDayId(List<PlanDay> days, Map<int, DateTime> lastDates) {
  if (days.isEmpty) return null;
  final ordered = [...days]..sort((a, b) => a.position.compareTo(b.position));
  final lastDone = _mostRecentIndex(ordered, lastDates);
  if (lastDone == null) return ordered.first.id;
  return ordered[(lastDone + 1) % ordered.length].id;
}

int? _mostRecentIndex(List<PlanDay> ordered, Map<int, DateTime> lastDates) {
  int? index;
  DateTime? latest;
  for (final (i, day) in ordered.indexed) {
    final date = lastDates[day.id];
    if (date == null) continue;
    if (latest != null && !date.isAfter(latest)) continue;
    index = i;
    latest = date;
  }
  return index;
}
