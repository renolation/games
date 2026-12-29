import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/entities/hero_stats.dart';
import '../../../battle/domain/services/hero_growth.dart';
import '../entities/daily_boss.dart';

/// Dựng trùm vừa sức người chơi: máu và công tính theo năm tướng mạnh nhất, nên
/// người mới và người chơi lâu đều gặp cùng một bài toán.
abstract final class BossTeam {
  static const _bossSlot = 5;
  static const _minionSlots = [1, 3];
  static const _minionAttack = 0.35;
  static const _minionHealth = 0.03;

  static int powerOf(List<BattleMember> strongest) => strongest.fold(
    0,
    (sum, member) => sum + HeroGrowth.statsOf(member).power,
  );

  static List<BattleMember> build(
    DailyBoss boss,
    Map<String, HeroProfile> heroes, {
    required double health,
    required List<BattleMember> strongest,
  }) {
    final count = strongest.length;
    final level = (strongest.fold(0, (sum, it) => sum + it.level) / count)
        .round();
    final attack =
        strongest.fold(0, (sum, it) => sum + HeroGrowth.statsOf(it).attack) /
        count;
    final power = powerOf(strongest);

    BattleMember build(
      String heroId,
      int slot,
      double wantedAttack,
      double wantedHealth,
    ) {
      final bare = BattleMember(
        hero: heroes[heroId]!,
        slot: slot,
        level: level,
        breakthrough: 0,
      );
      final stats = HeroGrowth.statsOf(bare);
      final scale = wantedAttack / stats.attack;
      return BattleMember(
        hero: bare.hero,
        slot: slot,
        level: level,
        // Không dùng nội tại của tướng, chỉ luật riêng của trùm.
        breakthrough: 0,
        scale: scale,
        gear: HeroStats(
          health: (wantedHealth / scale).round() - stats.health,
          attack: 0,
          defense: 0,
          speed: 0,
        ),
      );
    }

    return [
      build(boss.heroId, _bossSlot, attack * boss.attack, power * health),
      for (final (index, id) in boss.minions.indexed)
        build(
          id,
          _minionSlots[index],
          attack * _minionAttack,
          power * _minionHealth,
        ),
    ];
  }
}
