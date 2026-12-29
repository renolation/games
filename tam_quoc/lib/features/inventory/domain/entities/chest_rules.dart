import '../../../../core/entities/hero_traits.dart';
import '../../../../core/entities/reward.dart';

/// Một dòng trong rương: trúng [chance] phần trăm thì có quà, mảnh hoặc đồ.
typedef ChestRoll = ({int chance, Reward reward, int shards, bool hasGear});

class ChestRules {
  const ChestRules({
    required this.chests,
    required this.gearTiers,
    required this.shardOdds,
    required this.shardsPerHero,
  });

  /// [minutes] là vàng và kinh nghiệm chắc chắn có, tính bằng phút treo máy.
  final Map<ItemKind, ({int minutes, List<ChestRoll> rolls})> chests;

  /// Bậc trang bị có thể rơi, theo chương.
  final List<List<int>> gearTiers;

  /// Phần trăm ra mảnh của tướng mỗi bậc.
  final Map<Rarity, int> shardOdds;

  /// Số mảnh để ghép thành một tướng.
  final Map<Rarity, int> shardsPerHero;

  /// Phần trăm ra trang bị của một rương.
  int gearChance(ItemKind chest) => chests[chest]!.rolls
      .where((roll) => roll.hasGear)
      .fold(0, (sum, roll) => sum + roll.chance);
}
