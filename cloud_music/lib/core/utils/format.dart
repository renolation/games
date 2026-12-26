/// 3:48 hoặc 1:02:09.
String formatDuration(Duration value) {
  final total = value.isNegative ? 0 : value.inSeconds;
  final hours = total ~/ 3600;
  final minutes = total ~/ 60 % 60;
  final seconds = (total % 60).toString().padLeft(2, '0');
  return hours > 0
      ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
}

/// 31 min hoặc 3 hr 2 min.
String formatLength(Duration value) {
  final minutes = (value.inSeconds / 60).round();
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} hr' : '${minutes ~/ 60} hr $rest min';
}

String formatBytes(int bytes) {
  const mb = 1000 * 1000;
  if (bytes >= 1000 * mb) {
    return '${(bytes / (1000 * mb)).toStringAsFixed(1)} GB';
  }
  if (bytes >= mb) return '${(bytes / mb).round()} MB';
  return bytes == 0 ? '0 MB' : '1 MB';
}

/// "today", "yesterday", "3 days ago".
String formatDaysAgo(DateTime when, DateTime now) {
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(when.year, when.month, when.day)).inDays;
  return switch (days) {
    <= 0 => 'today',
    1 => 'yesterday',
    _ => '$days days ago',
  };
}
