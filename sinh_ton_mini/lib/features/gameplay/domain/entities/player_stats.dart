import '../balance.dart';
import 'upgrade_type.dart';

/// Chỉ số của người chơi sau khi cộng nâng cấp vĩnh viễn và nâng cấp trong ván.
class PlayerStats {
  const PlayerStats._({
    required this.maxHp,
    required this.damage,
    required this.fireInterval,
    required this.moveSpeed,
    required this.bulletCount,
    required this.magnetRadius,
  });

  factory PlayerStats({
    int permanentHpLevel = 0,
    int permanentDamageLevel = 0,
    Map<UpgradeType, int> upgrades = const {},
  }) {
    int level(UpgradeType type) => upgrades[type] ?? 0;
    final baseDamage =
        Balance.bulletDamage +
        permanentDamageLevel * Balance.permanentDamagePerLevel;
    return PlayerStats._(
      maxHp:
          Balance.playerHp +
          permanentHpLevel * Balance.permanentHpPerLevel +
          level(UpgradeType.maxHp) * Balance.hpPerUpgrade,
      damage:
          baseDamage *
          (1 + level(UpgradeType.damage) * Balance.damagePerUpgrade),
      // Nâng cấp tăng số phát mỗi giây, nên khoảng cách giữa hai phát chia ra.
      fireInterval:
          Balance.fireInterval /
          (1 + level(UpgradeType.fireRate) * Balance.fireRatePerUpgrade),
      moveSpeed:
          Balance.playerSpeed *
          (1 + level(UpgradeType.moveSpeed) * Balance.moveSpeedPerUpgrade),
      bulletCount: 1 + level(UpgradeType.extraBullet),
      magnetRadius:
          Balance.magnetRadius *
          (1 + level(UpgradeType.magnet) * Balance.magnetPerUpgrade),
    );
  }

  final int maxHp;
  final double damage;
  final double fireInterval;
  final double moveSpeed;
  final int bulletCount;
  final double magnetRadius;

  Object get _values =>
      (maxHp, damage, fireInterval, moveSpeed, bulletCount, magnetRadius);

  @override
  bool operator ==(Object other) =>
      other is PlayerStats && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
