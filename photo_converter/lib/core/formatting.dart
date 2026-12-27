import 'app_strings.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// 12 December, with the year when it is not the current one.
String formatDay(DateTime day, DateTime now) {
  final text = '${day.day} ${_months[day.month - 1]}';
  return day.year == now.year ? text : '$text ${day.year}';
}

String formatRecentDay(DateTime date, DateTime now) {
  // Counted in UTC, where every day has 24 hours.
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  return switch (days) {
    0 => AppStrings.today,
    1 => AppStrings.yesterday,
    _ => formatDay(date, now),
  };
}

/// Sizes the way phones show them, with 1 MB as a million bytes.
String formatBytes(int bytes) {
  if (bytes < 1000000) return '${(bytes / 1000).ceil()} KB';
  if (bytes < 10000000) return '${(bytes / 1000000).toStringAsFixed(1)} MB';
  if (bytes < 1000000000) return '${(bytes / 1000000).round()} MB';
  return '${(bytes / 1000000000).toStringAsFixed(1)} GB';
}
