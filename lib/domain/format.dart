import 'package:intl/intl.dart';

const _none = '—';

/// Formats a rest or elapsed time in seconds the way the paper plan does:
/// `1'`, `1'30"`, `45"`.
String formatRest(int? s) {
  if (s == null) return _none;
  final minutes = s ~/ 60;
  final seconds = s % 60;
  if (minutes == 0) return '$seconds"';
  if (seconds == 0) return "$minutes'";
  return "$minutes'${seconds.toString().padLeft(2, '0')}\"";
}

/// The shortest and the longest rest that a user can type.
const minRestSeconds = 5;
const maxRestSeconds = 900;

/// Optional minutes with `:` or `'`, then optional seconds with an optional
/// `"`: `90`, `1:30`, `2'`, `1'30"`, `45"`.
final _restPattern = RegExp(r'''^(?:(\d{1,2})[:'])?(\d{1,3})?"?$''');

/// Parses a user-typed rest into seconds. Returns null when the text has no
/// rest, or when the rest is outside [minRestSeconds]–[maxRestSeconds].
int? parseRest(String text) {
  final match = _restPattern.firstMatch(text.replaceAll(' ', ''));
  if (match == null || (match[1] == null && match[2] == null)) return null;
  final minutes = int.parse(match[1] ?? '0');
  final seconds = int.parse(match[2] ?? '0');
  if (match[1] != null && seconds >= 60) return null;
  final total = minutes * 60 + seconds;
  if (total < minRestSeconds || total > maxRestSeconds) return null;
  return total;
}

/// Formats a target as `4x10`, `10 min`, or `—` when nothing is set.
String formatTarget({int? sets, int? reps, int? durationSeconds}) {
  if (durationSeconds != null) return _formatDuration(durationSeconds);
  if (sets != null && reps != null) return '${sets}x$reps';
  if (sets != null) return '${sets}x';
  if (reps != null) return 'x$reps';
  return _none;
}

String _formatDuration(int seconds) {
  if (seconds % 60 != 0) return formatRest(seconds);
  return '${seconds ~/ 60} min';
}

/// Formats kilograms with the current `Intl.defaultLocale`: `30 kg`, `7,5 kg`.
String formatWeight(double? kg) {
  if (kg == null) return _none;
  return '${NumberFormat('#,##0.##').format(kg)} kg';
}

/// Parses a user-typed weight, accepting both `7,5` and `7.5`.
double? parseWeight(String? text) {
  final normalized = text?.trim().replaceAll(',', '.') ?? '';
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) return null;
  return value;
}

/// Empty is valid: a set can be logged without a weight.
bool isValidWeight(String? text) {
  if (text == null || text.trim().isEmpty) return true;
  final kg = parseWeight(text);
  return kg != null && kg >= 0 && kg <= 500;
}

/// Formats a number for an input field, without grouping: `30`, `7,5`.
String formatNumber(num value) => NumberFormat('0.##').format(value);

/// One set in short form: `30×10`, `×10` without a weight, `10 min` for a
/// timed set.
String formatSetShort({double? weightKg, int? reps, int? durationSeconds}) {
  if (durationSeconds != null) return _formatDuration(durationSeconds);
  final weight = weightKg == null ? '' : formatNumber(weightKg);
  return '$weight×${reps ?? _none}';
}

/// The days of the month whose Italian number starts with a vowel sound:
/// `uno`, `otto`, `undici`.
const _elidedDays = {1, 8, 11};

/// The select key of `dal`/`dall'` before the day of [date]: `yes` for
/// `dall'8 nov`, `other` for `dal 3 nov`.
String sinceElision(DateTime date) =>
    _elidedDays.contains(date.day) ? 'yes' : 'other';

/// The local calendar day of [local] as a UTC midnight. Differences between
/// such days are whole days, also across a daylight saving change.
DateTime calendarDay(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);
