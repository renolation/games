/// Toàn bộ chữ hiển thị cho người chơi.
abstract final class AppStrings {
  static const appName = 'Sinh tồn mini';

  // Trang chủ
  static const homeTitle = 'SINH TỒN MINI';
  static const play = 'CHƠI';
  static const permanentUpgrades = 'NÂNG CẤP VĨNH VIỄN';
  static const permanentHp = 'Máu +10';
  static const permanentDamage = 'Sát thương +2';
  static const settings = 'Cài đặt';
  static String homeSummary(String best, String coins) =>
      'Kỷ lục $best · $coins xu';
  static String permanentLevel(int level, int max, int? cost) =>
      cost == null ? 'Cấp $level/$max · Tối đa' : 'Cấp $level/$max · $cost xu';

  // Đang chơi
  static const pauseTooltip = 'Tạm dừng';
  static String hudStatus(int hp, int maxHp, int level, int kills) =>
      'Máu $hp/$maxHp · Cấp $level · Hạ $kills';

  // Chọn nâng cấp
  static const chooseUpgrade = 'Chọn 1 nâng cấp';
  static const upgradeDamage = 'Sát thương +25%';
  static const upgradeFireRate = 'Tốc độ bắn +15%';
  static const upgradeMoveSpeed = 'Tốc độ chạy +10%';
  static const upgradeMaxHp = 'Máu tối đa +20';
  static const upgradeExtraBullet = 'Đạn thêm +1';
  static const upgradeMagnet = 'Hút XP +30%';
  static const watchToReroll = 'Xem video: đổi 3 lựa chọn';
  static const oncePerRun = '1 lần mỗi ván';
  static String levelUp(int level) => 'LÊN CẤP $level';
  static String upgradeLevel(int current) =>
      current == 0 ? 'Mới' : 'Cấp $current → ${current + 1}';

  // Tạm dừng
  static const paused = 'TẠM DỪNG';
  static const resume = 'Tiếp tục';
  static const abandonRun = 'Bỏ ván';

  // Hồi sinh
  static const defeated = 'GỤC NGÃ!';
  static const watchToRevive = 'Xem video: hồi sinh';
  static const reviveReward = 'Hồi 50% máu, đẩy lùi quái · 1 lần mỗi ván';
  static const declineRevive = 'Không, xem kết quả';
  static String survivedFor(String time) => 'Bạn đã trụ được $time';

  // Kết quả
  static const finished = 'KẾT THÚC';
  static const points = 'điểm';
  static const time = 'Thời gian';
  static const kills = 'Quái đã hạ';
  static const coinsEarned = 'Xu nhận';
  static const watchToDoubleCoins = 'Xem video: x2 xu';
  static const playAgain = 'Chơi lại';
  static const home = 'Trang chủ';
  static String extraCoins(int coins) => 'Nhận thêm $coins xu';

  // Cài đặt
  static const settingsTitle = 'CÀI ĐẶT';
  static const adPrivacy = 'Quyền riêng tư quảng cáo';
  static const back = 'Quay lại';
  static String music(bool on) => 'Nhạc: ${_onOff(on)}';
  static String sound(bool on) => 'Âm thanh: ${_onOff(on)}';
  static String vibration(bool on) => 'Rung: ${_onOff(on)}';
  static String _onOff(bool on) => on ? 'Bật' : 'Tắt';
}
