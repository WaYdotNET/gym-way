import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/domain/next_day.dart';

PlanDay _day(int id, int position) => PlanDay(
  id: id,
  planId: 1,
  position: position,
  name: 'Giorno $id',
  focus: '',
);

/// Listed out of position order, so the tests also cover the sorting.
final _days = [_day(30, 3), _day(10, 1), _day(20, 2)];

void main() {
  test('is null without days', () {
    expect(nextDayId([], {}), isNull);
  });

  test('is the first day when no day was done', () {
    expect(nextDayId(_days, {}), 10);
  });

  test('is the day after the most recently done day', () {
    final lastDates = {10: DateTime(2026, 9, 1), 20: DateTime(2026, 9, 3)};

    expect(nextDayId(_days, lastDates), 30);
  });

  test('wraps around to the first day after the last day', () {
    final lastDates = {
      10: DateTime(2026, 9, 1),
      20: DateTime(2026, 9, 3),
      30: DateTime(2026, 9, 5),
    };

    expect(nextDayId(_days, lastDates), 10);
  });

  test('follows the most recent date, not the position', () {
    final lastDates = {
      20: DateTime(2026, 9, 1),
      30: DateTime(2026, 9, 3),
      10: DateTime(2026, 9, 5),
    };

    expect(nextDayId(_days, lastDates), 20);
  });
}
