import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/resource_bag.dart';
import 'gear.dart';

typedef BreakthroughCost = ({int from, int to, ResourceBag cost});

/// Giá nuôi tướng và bảng trang bị, đọc từ `assets/data/economy.json`.
class HeroEconomy {
  const HeroEconomy({
    required this.levelGold,
    required this.levelExp,
    required this.breakthroughs,
    required this.starCopies,
    required this.gearTypes,
    required this.enhanceGold,
    required this.enhanceRefund,
  });

  /// Giá lên từ cấp `i + 1`.
  final List<int> levelGold;
  final List<int> levelExp;
  final List<BreakthroughCost> breakthroughs;

  /// Số bản trùng để lên từ `i + 1` sao.
  final List<int> starCopies;
  final Map<String, GearType> gearTypes;

  /// Giá cường hóa từ mức `i`.
  final List<int> enhanceGold;

  /// Phần trăm vàng cường hóa trả lại khi bán.
  final int enhanceRefund;

  /// Null khi món đồ đã cường hóa hết mức.
  ResourceBag? enhanceCost(GearItem item) => item.level >= GearItem.maxLevel
      ? null
      : ResourceBag({GameResource.gold: enhanceGold[item.level]});

  int sellPrice(GearItem item) {
    final spent = enhanceGold.take(item.level).fold(0, (a, b) => a + b);
    return gearTypes[item.typeId]!.sellGold + spent * enhanceRefund ~/ 100;
  }

  /// Tổng giá để lên [times] cấp kể từ [level].
  ResourceBag levelCost(int level, [int times = 1]) {
    var total = ResourceBag.empty;
    for (var i = level - 1; i < level - 1 + times; i++) {
      total += ResourceBag({
        GameResource.gold: levelGold[i],
        GameResource.exp: levelExp[i],
      });
    }
    return total;
  }
}
