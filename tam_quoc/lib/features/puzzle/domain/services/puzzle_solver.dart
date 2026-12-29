import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/battle_report.dart';
import '../../../battle/domain/entities/battle_rules.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/services/battle_engine.dart';
import '../entities/puzzle.dart';
import '../entities/puzzle_plan.dart';

typedef PuzzleResult = ({bool isWin, bool isFast, bool isUnhurt});

/// Dựng trận của một thế và chấm sao.
abstract final class PuzzleSolver {
  static List<BattleMember> allies(
    Puzzle puzzle,
    PuzzlePlan plan,
    Map<String, HeroProfile> heroes,
  ) => [
    // Theo số ô chứ không theo lúc đặt, để cùng cách xếp luôn ra cùng trận.
    for (final slot in plan.slots.keys.toList()..sort())
      BattleMember(
        hero: heroes[plan.slots[slot]]!,
        slot: slot,
        level: puzzle.level,
        stars: puzzle.stars,
      ),
  ];

  static List<BattleMember> enemies(
    Puzzle puzzle,
    Map<String, HeroProfile> heroes,
  ) => [
    for (final MapEntry(key: slot, value: id) in puzzle.enemies.entries)
      BattleMember(
        hero: heroes[id]!,
        slot: slot,
        level: puzzle.enemyLevel,
        stars: puzzle.enemyStars,
      ),
  ];

  static BattleRules rulesOf(PuzzlePlan plan) => BattleRules(
    ally: SideRules(
      openerSlot: switch (plan.openerId) {
        null => null,
        final id => plan.slotOf(id),
      },
    ),
  );

  static BattleReport play(
    Puzzle puzzle,
    PuzzlePlan plan,
    Map<String, HeroProfile> heroes, {
    int? seed,
  }) => BattleEngine.run(
    allies: allies(puzzle, plan, heroes),
    enemies: enemies(puzzle, heroes),
    seed: seed ?? puzzle.seed,
    rules: rulesOf(plan),
  );

  static PuzzleResult judge(Puzzle puzzle, BattleReport report) => (
    isWin: report.isWin,
    isFast: report.isWin && report.rounds <= puzzle.roundGoal,
    isUnhurt:
        report.isWin &&
        report.units.every((unit) => unit.isEnemy || unit.last.health > 0),
  );

  static int starsOf(PuzzleResult result) =>
      [result.isWin, result.isFast, result.isUnhurt].where((it) => it).length;

  /// Cách xếp lúc mới mở thế: lấp lần lượt các ô, người đầu tiên mở màn.
  static PuzzlePlan openingPlan(Puzzle puzzle) => PuzzlePlan({
    for (final (index, id) in puzzle.heroIds.indexed)
      puzzle.shape.slots[index]: id,
  }, puzzle.heroIds.first);

  /// Mọi cách xếp của một thế.
  static Iterable<PuzzlePlan> plansOf(Puzzle puzzle) sync* {
    for (final slots in _place(puzzle.heroIds, puzzle.shape.slots)) {
      for (final id in puzzle.heroIds) {
        yield PuzzlePlan(slots, id);
      }
    }
  }

  static Iterable<Map<int, String>> _place(
    List<String> heroIds,
    List<int> free,
  ) sync* {
    if (heroIds.isEmpty) {
      yield const {};
      return;
    }
    for (final slot in free) {
      final rest = [
        for (final other in free)
          if (other != slot) other,
      ];
      for (final others in _place(heroIds.sublist(1), rest)) {
        yield {slot: heroIds.first, ...others};
      }
    }
  }
}
