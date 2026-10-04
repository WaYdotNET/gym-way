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
}
