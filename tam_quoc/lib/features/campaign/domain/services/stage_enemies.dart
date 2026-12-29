import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/entities/skill.dart';
import '../../../battle/domain/services/hero_growth.dart';
import '../entities/stage.dart';

/// Dựng đội địch của một ải.
abstract final class StageEnemies {
  /// Trùm từ mức Khó: dưới nửa máu thì hồi 25% và công +30%.
  static const _rage = Passive(
    name: 'Nổi Giận',
    onHalfHealth: (attack: 30, resist: 0, shield: 0, heal: 25),
  );

  /// Trùm mức Ác Mộng: cả đội địch có khiên 15% máu đầu trận.
  static const _guard = Passive(
    name: 'Hộ Trận',
    onStart: (teamShield: 15, shield: 0, attackDown: 0, defenseDown: 0),
  );

  static List<Passive> bossPassives(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.normal => const [],
        Difficulty.hard => const [_rage],
        Difficulty.nightmare => const [_rage, _guard],
      };

  static List<BattleMember> membersOf(
    Stage stage,
    Map<String, HeroProfile> heroes, {
    double extraScale = 1,
  }) => [
    for (final enemy in stage.enemies)
      BattleMember(
        hero: heroes[enemy.heroId]!,
        slot: enemy.slot,
        level: enemy.level,
        scale: enemy.scale * extraScale,
        extraPassives: enemy.heroId == stage.bossId
            ? bossPassives(stage.difficulty)
            : const [],
      ),
  ];

  static int powerOf(List<BattleMember> members) =>
      members
          .fold<double>(
            0,
            (sum, member) =>
                sum + HeroGrowth.statsOf(member).power * member.scale,
          )
          .round() ~/
      10 *
      10;
}
