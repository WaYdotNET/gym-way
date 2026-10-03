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
