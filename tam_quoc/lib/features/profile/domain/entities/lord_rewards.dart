import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/resource_bag.dart';
import '../../../../core/entities/reward.dart';

/// Quà mỗi lần chúa công lên cấp. Vàng tăng theo cấp.
class LordRewards {
  const LordRewards({required this.each, required this.goldPerLevel});

  final Reward each;
  final int goldPerLevel;

  /// Quà dồn của các cấp sau [from] tới [to].
  Reward between(int from, int to) {
    var total = Reward.none;
    for (var level = from + 1; level <= to; level++) {
      total +=
          each +
          Reward(
            resources: ResourceBag({GameResource.gold: goldPerLevel * level}),
          );
    }
    return total;
  }
}
