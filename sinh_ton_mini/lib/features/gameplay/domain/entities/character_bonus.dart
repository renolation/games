import 'stat_type.dart';
import 'weapon.dart';

/// Điểm mạnh và điểm yếu của một nhân vật, cộng vào chỉ số từ đầu ván.
class CharacterBonus {
  const CharacterBonus({
    this.stats = const {},
    this.groupDamage = const {},
    this.enemySlowPercent = 0,
    this.healEverySeconds,
  });

  final Map<StatType, double> stats;

  /// Phần trăm sát thương cộng riêng cho từng nhóm vũ khí.
  final Map<WeaponGroup, double> groupDamage;

  /// Quái thường đi chậm lại; trùm không bị ảnh hưởng.
  final double enemySlowPercent;

  /// Cứ chừng này giây thì hồi 1 máu, ngoài chỉ số Hồi máu. null là không có.
  final double? healEverySeconds;
}
