import 'dart:math';

import '../balance.dart';
import 'stat_type.dart';
import 'weapon.dart';

/// Chỉ số sau khi cộng mọi nguồn. Các phần trăm cùng loại đã được cộng với
/// nhau; ở đây mới nhân vào giá trị gốc.
class CombatStats {
  CombatStats({
    Map<StatType, double> totals = const {},
    Map<WeaponGroup, double> groupDamage = const {},
  }) : _totals = Map.unmodifiable(totals),
       _groupDamage = Map.unmodifiable(groupDamage);

  final Map<StatType, double> _totals;
  final Map<WeaponGroup, double> _groupDamage;

  /// Giá trị có hiệu lực, không vượt giới hạn của chỉ số.
  double operator [](StatType stat) =>
      min(_totals[stat] ?? 0, Balance.statLimits[stat] ?? double.infinity);

  bool isCapped(StatType stat) => switch (Balance.statLimits[stat]) {
    final limit? => (_totals[stat] ?? 0) >= limit,
    null => false,
  };

  /// Đồ có điểm trừ mua được không giới hạn, nên phải chặn dưới để máu và tốc
  /// độ không về 0 hoặc âm.
  double _factor(double percent) =>
      1 + max(percent, Balance.minPercentBonus) / 100;

  int get maxHp => max(1, (Balance.playerHp + this[StatType.maxHp]).round());
  double get moveSpeed =>
      Balance.playerSpeed * _factor(this[StatType.moveSpeed]);
  double get magnetRadius =>
      Balance.magnetRadius * _factor(this[StatType.magnet]);

  /// Máu mất khi trúng một đòn [damage]. Giáp âm làm đòn mạnh thêm. Mỗi đòn
  /// luôn mất ít nhất 1 máu.
  int damageTaken(num damage) => max(
    1,
    (damage * (1 - this[StatType.armor] * Balance.armorPercent / 100)).round(),
  );

  bool dodges(Random random) => _chance(random, StatType.dodge);
  bool stealsLife(Random random) => _chance(random, StatType.lifesteal);
  bool isCritical(Random random) => _chance(random, StatType.crit);

  bool _chance(Random random, StatType stat) =>
      random.nextDouble() * 100 < this[stat];

  /// Sát thương mỗi viên, chưa tính chí mạng.
  double weaponDamage(Weapon weapon) =>
      weapon.baseDamage *
      _factor(this[StatType.damage] + (_groupDamage[weapon.spec.group] ?? 0));

  /// Tốc độ bắn tăng số phát mỗi giây, nên khoảng cách giữa hai phát chia ra.
  double weaponInterval(Weapon weapon) =>
      weapon.spec.interval / _factor(this[StatType.fireRate]);

  double weaponRange(Weapon weapon) =>
      weapon.spec.range * _factor(this[StatType.range]);
}
