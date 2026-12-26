/// Số liệu cho các tính năng quay lại hằng ngày. Gom một chỗ để dễ chỉnh.
///
/// Nằm riêng khỏi `balance.dart` (số liệu gameplay) vì đây là phần thưởng meta,
/// không ảnh hưởng cân bằng trận đấu. Mục tiêu và phần thưởng của từng loại
/// nhiệm vụ nằm ngay trong enum [DailyQuestType].
abstract final class DailyConfig {
  /// Thưởng xu điểm danh theo số ngày liên tiếp (ngày 1..7). Từ ngày 8 trở đi
  /// giữ ở mức cuối.
  static const loginStreakRewards = [20, 30, 40, 60, 80, 100, 150];

  /// Thời gian hồi của rương quảng cáo ở Trang chủ.
  static const adChestCooldown = Duration(hours: 3);

  /// Xu nhận được mỗi lần mở rương quảng cáo.
  static const adChestReward = 40;

  /// Số nhiệm vụ mỗi ngày.
  static const dailyQuestCount = 3;
}
