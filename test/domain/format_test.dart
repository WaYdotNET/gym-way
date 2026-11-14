import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/domain/format.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() => Intl.defaultLocale = 'it_IT');

  group('formatRest', () {
    test('whole minutes use the minute mark', () {
      expect(formatRest(60), "1'");
    });

    test('minutes and seconds use both marks', () {
      expect(formatRest(90), "1'30\"");
    });

    test('under a minute uses the second mark', () {
      expect(formatRest(45), '45"');
    });

    test('null is a dash', () {
      expect(formatRest(null), '—');
    });
  });

  group('formatTarget', () {
    test('sets and reps read as sets x reps', () {
      expect(formatTarget(sets: 4, reps: 10), '4x10');
    });

    test('a duration reads in minutes', () {
      expect(formatTarget(durationSeconds: 600), '10 min');
    });

    test('no target is a dash', () {
      expect(formatTarget(), '—');
    });
  });

  group('formatWeight', () {
    test('whole kilograms have no decimals', () {
      expect(formatWeight(30), '30 kg');
    });

    test('decimals use the Italian comma', () {
      expect(formatWeight(7.5), '7,5 kg');
    });

    test('null is a dash', () {
      expect(formatWeight(null), '—');
    });
  });

  group('parseWeight', () {
    test('accepts a decimal comma', () {
      expect(parseWeight('7,5'), 7.5);
    });

    test('empty text is null', () {
      expect(parseWeight(''), isNull);
    });

    test('non-numeric text is null', () {
      expect(parseWeight('abc'), isNull);
    });
  });

  group('parseRest', () {
    test('a plain number is seconds', () {
      expect(parseRest('90'), 90);
    });

    test('minutes and seconds with a colon', () {
      expect(parseRest('1:30'), 90);
    });

    test('whole minutes with the minute mark', () {
      expect(parseRest("2'"), 120);
    });

    test('minutes and seconds with both marks', () {
      expect(parseRest('1\'30"'), 90);
    });

    test('seconds with the second mark', () {
      expect(parseRest('45"'), 45);
    });

    test('empty text is null', () {
      expect(parseRest(''), isNull);
    });

    test('non-numeric text is null', () {
      expect(parseRest('abc'), isNull);
    });

    test('zero is below the range', () {
      expect(parseRest('0'), isNull);
    });

    test('1000 seconds is above the range', () {
      expect(parseRest('1000'), isNull);
    });

    test('5 seconds is the lower limit', () {
      expect(parseRest('5'), 5);
    });

    test('15 minutes is the upper limit', () {
      expect(parseRest('15:00'), 900);
    });

    test('seconds after a colon stay under 60', () {
      expect(parseRest('1:75'), isNull);
    });
  });

  group('isValidWeight', () {
    test('an empty weight is valid', () {
      expect(isValidWeight(''), isTrue);
    });

    test('a decimal comma weight is valid', () {
      expect(isValidWeight('7,5'), isTrue);
    });

    test('500 kg is the upper limit', () {
      expect(isValidWeight('500'), isTrue);
    });

    test('above 500 kg is invalid', () {
      expect(isValidWeight('500,5'), isFalse);
    });

    test('a negative weight is invalid', () {
      expect(isValidWeight('-1'), isFalse);
    });

    test('text is invalid', () {
      expect(isValidWeight('abc'), isFalse);
    });
  });

  group('formatNumber', () {
    test('a whole number has no decimals', () {
      expect(formatNumber(30.0), '30');
    });

    test('a decimal uses the comma', () {
      expect(formatNumber(7.5), '7,5');
    });

    test('a large number has no grouping', () {
      expect(formatNumber(1200), '1200');
    });
  });

  group('formatSetShort', () {
    test('a weighted set reads as weight × reps', () {
      expect(formatSetShort(weightKg: 32.5, reps: 8), '32,5×8');
    });

    test('a set without a weight shows only the reps', () {
      expect(formatSetShort(reps: 10), '×10');
    });

    test('a timed set reads in minutes', () {
      expect(formatSetShort(durationSeconds: 600), '10 min');
    });
  });

  group('calendarDay', () {
    test('Monday evening to next Monday morning is 7 days', () {
      final mondayEvening = calendarDay(DateTime(2026, 9, 21, 19));
      final nextMondayMorning = calendarDay(DateTime(2026, 9, 28, 9));

      expect(nextMondayMorning.difference(mondayEvening).inDays, 7);
    });

    test('a daylight saving change keeps whole days', () {
      final beforeChange = calendarDay(DateTime(2026, 10, 24, 23));
      final afterChange = calendarDay(DateTime(2026, 10, 25, 1));

      expect(afterChange.difference(beforeChange).inDays, 1);
    });
  });

  group('sinceElision', () {
    test('elides before 1, 8 and 11', () {
      final keys = [
        1,
        8,
        11,
      ].map((day) => sinceElision(DateTime(2026, 11, day)));

      expect(keys, ['yes', 'yes', 'yes']);
    });

    test('does not elide before 3 and 18', () {
      final keys = [3, 18].map((day) => sinceElision(DateTime(2026, 11, day)));

      expect(keys, ['other', 'other']);
    });
  });
}
