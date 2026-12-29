/// Một ngày theo lịch của máy người chơi, dùng cho các lượt đặt lại lúc 0 giờ.
class GameDay implements Comparable<GameDay> {
  const GameDay(this.number);

  factory GameDay.of(DateTime time) {
    final local = time.toLocal();
    // Tính bằng UTC để ngày đổi giờ mùa hè (dài 23 hoặc 25 tiếng) không lệch.
    return GameDay(
      DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay,
    );
  }

  /// Còn bao lâu nữa tới 0 giờ.
  static Duration untilNext(DateTime now) {
    final local = now.toLocal();
    return DateTime(local.year, local.month, local.day + 1).difference(local);
  }

  /// Số ngày từ 1/1/1970, là giá trị ghi vào file lưu.
  final int number;

  /// Số thứ tự tuần, bắt đầu từ thứ Hai. 1/1/1970 là thứ Năm.
  int get week => (number + 3) ~/ 7;

  /// 0 là thứ Hai, 6 là Chủ nhật.
  int get weekday => (number + 3) % 7;

  int daysSince(GameDay earlier) => number - earlier.number;

  bool isAfter(GameDay other) => number > other.number;

  /// Các lượt ghi ngày [saved] đã hết hạn chưa. Lùi giờ một ngày, như khi bay
  /// sang múi giờ khác, thì chưa. Ngày đã ghi nằm xa trong tương lai là do giờ
  /// máy từng bị chỉnh sai: đặt lại, để người chơi không bị khóa tới ngày đó.
  bool startsAfter(GameDay saved) =>
      isAfter(saved) || saved.number - number > 1;

  @override
  int compareTo(GameDay other) => number.compareTo(other.number);

  @override
  bool operator ==(Object other) => other is GameDay && other.number == number;

  @override
  int get hashCode => number.hashCode;

  @override
  String toString() => 'GameDay($number)';
}
