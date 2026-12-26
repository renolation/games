import '../../../gameplay/domain/balance.dart';

/// Sáu nâng cấp vĩnh viễn mua bằng xu, giữ mãi giữa các ván.
enum PermanentUpgradeType { hp, damage, speed, magnet, startingGems, armor }

/// Giá để mua cấp kế tiếp khi đang ở [level], hoặc null khi đã đầy. Giáp đắt
/// hơn các nâng cấp khác.
int? permanentUpgradeCost(PermanentUpgradeType type, int level) {
  if (level >= Balance.permanentMaxLevel) return null;
  final base = type == PermanentUpgradeType.armor
      ? Balance.permanentArmorCostPerLevel
      : Balance.permanentCostPerLevel;
  return base * (level + 1);
}
