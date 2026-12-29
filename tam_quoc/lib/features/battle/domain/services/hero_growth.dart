import '../../../../core/entities/hero_traits.dart';
import '../entities/battle_member.dart';
import '../entities/hero_profile.dart';
import '../entities/hero_stats.dart';

typedef _Base = ({int health, int attack, int defense, int speed});

/// Chỉ số của tướng theo cấp, sao, đột phá. Chuyển từ `luat.js`.
abstract final class HeroGrowth {
  static const _perLevel = 0.1;
  static const _perStar = 0.08;
  static const _perBreakthrough = 0.05;

  static const Map<HeroRole, _Base> _bases = {
    HeroRole.attacker: (health: 1750, attack: 228, defense: 66, speed: 108),
    HeroRole.guardian: (health: 2400, attack: 158, defense: 98, speed: 88),
    HeroRole.strategist: (health: 1530, attack: 236, defense: 50, speed: 102),
    HeroRole.support: (health: 1650, attack: 212, defense: 56, speed: 96),
  };

  static const _rarityFactor = {
    Rarity.ssr: 1.04,
    Rarity.sr: 1.02,
    Rarity.r: 1.0,
    Rarity.n: 0.97,
  };

  /// Số lần đột phá ít nhất để lên được [level].
  static int breakthroughFor(int level) =>
      level <= 20 ? 0 : ((level - 20) / 10).ceil();

  /// Hệ số thủ trong công thức sát thương, tăng theo cấp người đánh.
  static double defenseScale(int level) => 300 * (1 + _perLevel * (level - 1));

  static HeroStats statsOf(BattleMember member) {
    final base = _baseStats(member.hero);
    final breakthrough = member.breakthrough ?? breakthroughFor(member.level);
    final factor =
        (1 + _perLevel * (member.level - 1)) *
        (1 + _perStar * (member.stars - 1)) *
        (1 + _perBreakthrough * breakthrough);
    final gear = member.gear;
    return member.boost.applyTo(
      HeroStats(
        health: (base.health * factor).round() + gear.health,
        attack: (base.attack * factor).round() + gear.attack,
        defense: (base.defense * factor).round() + gear.defense,
        speed: base.speed + gear.speed,
      ),
    );
  }

  static HeroStats _baseStats(HeroProfile hero) {
    final base = _bases[hero.role]!;
    final rarity = _rarityFactor[hero.rarity]!;

    // Lệch riêng từng tướng, tính từ tên: cộng vào chỗ này thì bớt chỗ kia.
    var hash = 2166136261;
    for (final rune in hero.name.runes) {
      hash = ((hash ^ rune) * 16777619) & 0xFFFFFFFF;
    }
    final health = (hash % 11 - 5) / 100;
    final defense = ((hash >> 8) % 11 - 5) / 100;
    final speed = (hash >> 16) % 11 - 5;

    return HeroStats(
      health: (base.health * rarity * (1 + health) / 10).round() * 10,
      attack: (base.attack * rarity * (1 - health * 0.8)).round(),
      defense: (base.defense * rarity * (1 + defense)).round(),
      speed: base.speed + speed - (defense * 40).round(),
    );
  }
}
