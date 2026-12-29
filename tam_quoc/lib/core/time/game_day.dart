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

  /// Số ngày từ 1/1/1970, là giá trị ghi vào file lưu.
  final int number;

  /// Số thứ tự tuần, bắt đầu từ thứ Hai. 1/1/1970 là thứ Năm.
  int get week => (number + 3) ~/ 7;

  int daysSince(GameDay earlier) => number - earlier.number;

  bool isAfter(GameDay other) => number > other.number;

  @override
  int compareTo(GameDay other) => number.compareTo(other.number);

  @override
  bool operator ==(Object other) => other is GameDay && other.number == number;

  @override
  int get hashCode => number.hashCode;

  @override
  String toString() => 'GameDay($number)';
}
