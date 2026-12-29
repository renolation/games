/// Thời gian đã trôi từ [since] tới [now], không quá [cap].
///
/// Giờ máy chạy lùi thì tính là 0: người chơi không được thêm và cũng không bị
/// trừ gì.
Duration elapsedSince(
  DateTime since, {
  required DateTime now,
  required Duration cap,
}) {
  final elapsed = now.difference(since);
  if (elapsed.isNegative) return Duration.zero;
  return elapsed > cap ? cap : elapsed;
}
