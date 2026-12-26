/// Chuỗi ngày điểm danh liên tiếp.
///
/// Phần thưởng tăng dần theo số ngày; bỏ lỡ một ngày thì chuỗi về 1.
class DailyStreak {
  const DailyStreak({this.streak = 0, this.lastClaimDay});

  /// Số ngày điểm danh liên tiếp. 0 khi chưa điểm danh lần nào.
  final int streak;

  /// Ngày điểm danh gần nhất theo [epochDay]; null khi chưa từng.
  final int? lastClaimDay;

  /// Chưa điểm danh trong ngày [today].
  bool canClaim(int today) => lastClaimDay != today;

  /// Chuỗi sẽ thành bao nhiêu nếu điểm danh hôm nay. Liền ngày hôm qua thì +1;
  /// bỏ lỡ hoặc lần đầu thì về 1; đã điểm danh hôm nay thì giữ nguyên.
  int pendingStreak(int today) {
    if (lastClaimDay == today) return streak;
    if (lastClaimDay == today - 1) return streak + 1;
    return 1;
  }

  /// Điểm danh ngày [today] với bảng thưởng [rewards] (chỉ số theo số ngày, kẹp
  /// ở mức cuối). Trả về chuỗi mới và số xu; xu bằng 0 nếu đã điểm danh hôm nay.
  (DailyStreak, int) claim(int today, {required List<int> rewards}) {
    if (lastClaimDay == today) return (this, 0);
    final next = pendingStreak(today);
    final reward = rewards[(next - 1).clamp(0, rewards.length - 1)];
    return (DailyStreak(streak: next, lastClaimDay: today), reward);
  }

  Object get _values => (streak, lastClaimDay);

  @override
  bool operator ==(Object other) =>
      other is DailyStreak && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
