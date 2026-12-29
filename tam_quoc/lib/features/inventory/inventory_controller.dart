import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/hero_traits.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/entities/stage.dart';
import '../heroes/heroes_di.dart';
import 'domain/entities/chest_rules.dart';
import 'domain/services/chest_opener.dart';
import 'inventory_di.dart';

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final chestRulesProvider = Provider<ChestRules>(
  (ref) => throw StateError('chestRulesProvider must be overridden'),
);

final chestOpenerProvider = Provider<ChestOpener>(
  (ref) => ChestOpener(
    ref.watch(chestRulesProvider),
    heroes: ref.watch(heroesProvider).values,
    gearTypes: ref.watch(heroEconomyProvider).gearTypes.values,
  ),
);

/// Mảnh của một tướng và số cần để ghép.
typedef ShardPile = ({String heroId, int count, int need});

/// Các chồng mảnh, sắp đủ ghép và gần đủ lên đầu.
final shardPilesProvider = Provider<List<ShardPile>>((ref) {
  final heroes = ref.watch(heroesProvider);
  final needs = ref.watch(chestRulesProvider).shardsPerHero;
  return [
    for (final MapEntry(key: id, value: count)
        in ref.watch(bagProvider).shards.entries)
      if (heroes[id] case final hero?)
        (heroId: id, count: count, need: needs[hero.rarity]!),
  ]..sort((a, b) {
    final byShare = (b.count / b.need).compareTo(a.count / a.need);
    return byShare != 0 ? byShare : a.heroId.compareTo(b.heroId);
  });
});

/// Có rương chưa mở hoặc mảnh ghép được.
final hasBagTodoProvider = Provider<bool>((ref) {
  final bag = ref.watch(bagProvider);
  return ref
          .watch(chestRulesProvider)
          .chests
          .keys
          .any((chest) => bag.countOf(chest) > 0) ||
      ref.watch(shardPilesProvider).any((pile) => pile.count >= pile.need);
});

final inventoryControllerProvider = Provider<InventoryController>(
  InventoryController.new,
);

class InventoryController {
  InventoryController(this._ref);

  final Ref _ref;

  /// Mở [count] rương; null khi không có đủ.
  Reward? openChests(ItemKind chest, int count) {
    if (count <= 0 || _ref.read(bagProvider).countOf(chest) < count) {
      return null;
    }
    final cleared = _ref.read(campaignProvider).normalCleared;
    final reward = _ref
        .read(chestOpenerProvider)
        .open(
          chest,
          count,
          chapter: Stage.chapterOf(cleared.clamp(1, Stage.count)),
          idleGain: (minutes) => _ref
              .read(campaignControllerProvider)
              .idleGain(Duration(minutes: minutes))
              .resourcesOnly,
          random: _ref.read(randomProvider),
        );
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(bagSlice, (bag) => bag.addItem(chest, -count));
      _ref.read(rewardGranterProvider).grant(draft, reward);
      _ref.read(activityTrackerProvider)(draft, Activity.chest, count);
    });
    return reward;
  }

  /// Ghép đủ mảnh thành tướng; false khi còn thiếu.
  bool merge(String heroId) {
    final need = _needOf(heroId);
    if (_ref.read(bagProvider).shardsOf(heroId) < need) return false;
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(bagSlice, (bag) => bag.addShards(heroId, -need));
      _ref.read(rewardGranterProvider).grant(draft, Reward(heroes: [heroId]));
    });
    return true;
  }

  /// Số mảnh SSR tự chọn sẽ dùng cho [heroId]: vừa đủ để ghép, hoặc hết số
  /// đang có.
  int wildShardsFor(String heroId) {
    final bag = _ref.read(bagProvider);
    final missing = _needOf(heroId) - bag.shardsOf(heroId);
    final have = bag.countOf(ItemKind.ssrShard);
    return missing <= 0
        ? 0
        : missing < have
        ? missing
        : have;
  }

  /// Đổi mảnh tự chọn thành mảnh của một tướng SSR.
  void useWildShards(String heroId) {
    if (_ref.read(heroesProvider)[heroId]!.rarity != Rarity.ssr) return;
    final amount = wildShardsFor(heroId);
    if (amount == 0) return;
    _ref
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            bagSlice,
            (bag) => bag
                .addItem(ItemKind.ssrShard, -amount)
                .addShards(heroId, amount),
          ),
        );
  }

  int _needOf(String heroId) => _ref
      .read(chestRulesProvider)
      .shardsPerHero[_ref.read(heroesProvider)[heroId]!.rarity]!;
}
