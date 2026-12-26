/// Rương quảng cáo ở Trang chủ: xem một video có thưởng để nhận xu, có thời
/// gian hồi giữa hai lần mở.
class AdChest {
  const AdChest({this.lastOpened});

  /// Lần mở gần nhất; null khi chưa mở lần nào (sẵn sàng ngay).
  final DateTime? lastOpened;

  bool isReady(DateTime now, Duration cooldown) =>
      lastOpened == null || !now.isBefore(lastOpened!.add(cooldown));

  /// Thời gian còn lại tới khi sẵn sàng; [Duration.zero] khi đã sẵn sàng.
  Duration remaining(DateTime now, Duration cooldown) {
    if (lastOpened == null) return Duration.zero;
    final left = lastOpened!.add(cooldown).difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  AdChest opened(DateTime now) => AdChest(lastOpened: now);

  @override
  bool operator ==(Object other) =>
      other is AdChest && other.lastOpened == lastOpened;

  @override
  int get hashCode => lastOpened.hashCode;
}
