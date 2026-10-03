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
}
