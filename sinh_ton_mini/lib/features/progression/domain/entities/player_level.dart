import '../../../gameplay/domain/balance.dart';

/// Level người chơi, giữ lại giữa các ván. Luôn tính ra từ tổng XP, không lưu
/// riêng, để hai con số không bao giờ lệch nhau.
class PlayerLevel {
  const PlayerLevel._(this.level, this.xp);

  factory PlayerLevel.fromTotalXp(int totalXp) {
    var level = 1;
    var xp = totalXp;
    while (xp >= Balance.playerXpToNext(level)) {
      xp -= Balance.playerXpToNext(level);
      level++;
    }
    return PlayerLevel._(level, xp);
  }

  final int level;

  /// XP đã có trong Level hiện tại.
  final int xp;

  int get xpNeeded => Balance.playerXpToNext(level);

  /// Tiến độ tới Level kế tiếp, từ 0 đến 1.
  double get progress => xp / xpNeeded;
}
