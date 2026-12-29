import '../../../../core/entities/bounty.dart';
import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/resource_bag.dart';
import '../../../../core/entities/reward.dart';
import '../../../battle/domain/entities/battle_rules.dart';

/// Mức đầu, rồi thêm một sau mỗi chừng này tầng.
typedef FloorGift = ({int base, int every});

typedef FloorRule = ({String name, String text, BattleRules rules});

/// Luật Leo Tháp. Tầng n là đội địch của ải n mạnh thêm [scale] lần.
class TowerRules {
  const TowerRules({
    required this.turns,
    required this.scale,
    required this.ember,
    required this.pill,
    required this.jade,
    required this.jadeAtTen,
    required this.sweepMinutes,
    required this.sweepEmber,
    required this.sweepPill,
    required this.floorRules,
  });

  static const floors = 300;

  /// Cứ chừng này tầng thì có thêm rương trang bị.
  static const chestEvery = 20;

  /// Cứ chừng này tầng thì có một luật riêng.
  static const ruleEvery = 5;

  final int turns;
  final double scale;
  final FloorGift ember;
  final FloorGift pill;
  final int jade;
  final int jadeAtTen;
  final int sweepMinutes;
  final FloorGift sweepEmber;
  final FloorGift sweepPill;
  final List<FloorRule> floorRules;

  /// Luật riêng của tầng; null là đánh như thường.
  FloorRule? ruleOf(int floor) => floor % ruleEvery != 0
      ? null
      : floorRules[(floor ~/ ruleEvery - 1) % floorRules.length];

  /// Thưởng lần đầu qua tầng.
  Reward rewardFor(int floor) => Reward(
    resources: ResourceBag({
      GameResource.jade: floor % 10 == 0 ? jadeAtTen : jade,
      GameResource.breakthroughPill: _at(pill, floor),
      GameResource.ember: _at(ember, floor),
    }),
    items: {if (floor % chestEvery == 0) ItemKind.gearChest: 1},
  );

  /// Thưởng một lượt quét lại các tầng tới [highest].
  Bounty sweepFor(int highest) => Bounty(
    idleMinutes: sweepMinutes,
    fixed: Reward(
      resources: ResourceBag({
        GameResource.breakthroughPill: _at(sweepPill, highest),
        GameResource.ember: _at(sweepEmber, highest),
      }),
    ),
  );

  /// Tầng tặng rương kế tiếp, tính cả [floor].
  static int nextChestFloor(int floor) =>
      (floor + chestEvery - 1) ~/ chestEvery * chestEvery;

  static int _at(FloorGift gift, int floor) => gift.base + floor ~/ gift.every;
}
