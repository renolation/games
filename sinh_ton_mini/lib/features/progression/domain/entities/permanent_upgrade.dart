import '../../../gameplay/domain/balance.dart';

enum PermanentUpgradeType { hp, damage }

/// Giá để mua cấp kế tiếp khi đang ở [level], hoặc null khi đã đầy.
int? permanentUpgradeCost(int level) => level >= Balance.permanentMaxLevel
    ? null
    : Balance.permanentCostPerLevel * (level + 1);
