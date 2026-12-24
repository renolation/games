import '../balance.dart';
import 'tier.dart';

enum WeaponGroup { gun, thrown, magic, melee }

enum WeaponType { pistol, shotgun, crossbow, dart, lightningStaff, woodenSword }

/// Số liệu gốc của một loại vũ khí ở Bậc I.
class WeaponSpec {
  const WeaponSpec({
    required this.group,
    required this.damage,
    required this.interval,
    required this.range,
    required this.price,
    this.pellets = 1,
    this.pierce = 0,
    this.chain = 0,
  });

  final WeaponGroup group;

  /// Sát thương của mỗi viên.
  final double damage;
  final double interval;
  final double range;
  final int price;

  /// Số viên bắn ra cùng lúc.
  final int pellets;

  /// Số quái mà đạn xuyên qua.
  final int pierce;

  /// Số quái mà sét nhảy sang sau con đầu tiên.
  final int chain;
}

/// Một món vũ khí người chơi mang hoặc cửa hàng bán.
class Weapon {
  const Weapon(this.type, [this.tier = Tier.one]);

  final WeaponType type;
  final Tier tier;

  WeaponSpec get spec => Balance.weapons[type]!;
  double get baseDamage => spec.damage * Balance.tierPower[tier]!;
  int get price => (spec.price * Balance.tierPrice[tier]!).round();

  /// Làm tròn xuống, để mua rồi bán không bao giờ có lời.
  int get sellPrice => price * Balance.sellPercent ~/ 100;

  /// Kết quả khi ghép với một món giống hệt, hoặc null ở bậc cao nhất.
  Weapon? get merged => switch (tier.next) {
    final next? => Weapon(type, next),
    null => null,
  };

  @override
  bool operator ==(Object other) =>
      other is Weapon && other.type == type && other.tier == tier;

  @override
  int get hashCode => Object.hash(type, tier);

  @override
  String toString() => 'Weapon(${type.name}, ${tier.name})';
}
