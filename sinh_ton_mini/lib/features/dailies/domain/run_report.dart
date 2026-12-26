/// Kết quả một ván, rút gọn để nhiệm vụ hằng ngày đọc. Thuần Dart, không phụ
/// thuộc gameplay; bên gameplay dựng đối tượng này rồi gửi sang.
///
/// Mỗi trường là giá trị của riêng ván vừa xong. Nhiệm vụ cộng dồn
/// ([QuestAggregate.sum]) hay lấy cao nhất ([QuestAggregate.best]) tuỳ loại.
class RunReport {
  const RunReport({
    this.kills = 0,
    this.gems = 0,
    this.levelsCleared = 0,
    this.itemsBought = 0,
    this.weaponsMerged = 0,
    this.bossKills = 0,
    this.oneGroupKills = 0,
    this.noReviveStreak = 0,
    this.inRunLevel = 0,
  });

  /// Số quái hạ trong ván.
  final int kills;

  /// Số ngọc nhặt được (tính theo số viên, chưa nhân phần thưởng Thêm ngọc).
  final int gems;

  /// Số màn qua được trong ván (đợt 1–9 dọn xong; hạ trùm tính thêm một màn).
  final int levelsCleared;

  /// Số món (đồ) đã mua ở cửa hàng.
  final int itemsBought;

  /// Số lần ghép vũ khí.
  final int weaponsMerged;

  /// Số trùm hạ được (0 hoặc 1 mỗi ván).
  final int bossKills;

  /// Số quái hạ nhiều nhất bằng một nhóm vũ khí trong ván.
  final int oneGroupKills;

  /// Chuỗi màn qua liền dài nhất mà không hồi sinh trong ván.
  final int noReviveStreak;

  /// Cấp trong ván cao nhất chạm tới.
  final int inRunLevel;
}
