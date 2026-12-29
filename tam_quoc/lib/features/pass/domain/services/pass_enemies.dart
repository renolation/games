import '../../../../core/entities/hero_traits.dart';
import '../../../../core/random/game_random.dart';
import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/entities/lineup.dart';
import '../../../battle/domain/services/hero_growth.dart';

/// Lập đội địch cho một chặng: đủ vai, sức đúng bằng [power].
abstract final class PassEnemies {
  static List<BattleMember> build(
    Map<String, HeroProfile> heroes, {
    required int seed,
    required int level,
    required double power,
    String? bossId,
  }) {
    final random = GameRandom(seed);
    final boss = heroes[bossId];
    final team = [?boss];
    final roles = [
      HeroRole.guardian,
      HeroRole.attacker,
      if (random.nextBool()) HeroRole.attacker else HeroRole.guardian,
      HeroRole.strategist,
      HeroRole.support,
    ];
    if (boss != null) roles.remove(boss.role);
    for (final role in roles) {
      final pool = [
        for (final hero in heroes.values)
          if (hero.role == role && !team.contains(hero)) hero,
      ];
      team.add(pool[random.nextInt(pool.length)]);
    }
    final shape =
        FormationShape.values[random.nextInt(FormationShape.values.length)];
    final lineup = Lineup(shape: shape).fill(team);
    // Trùm giữ phần sức gấp đôi mỗi người còn lại.
    final shares = {
      for (final hero in team) hero.id: hero.id == bossId ? 2.0 : 1.0,
    };
    final total = shares.values.fold(0.0, (sum, share) => sum + share);
    return [
      for (final hero in [...team])
        if (lineup.slotOf(hero.id) case final slot?)
          BattleMember(
            hero: hero,
            slot: slot,
            level: level,
            scale: _scaleFor(hero, level, power * shares[hero.id]! / total),
          ),
    ];
  }

  static double _scaleFor(HeroProfile hero, int level, double power) =>
      power /
      HeroGrowth.statsOf(BattleMember(hero: hero, slot: 1, level: level)).power;
}
