import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/drawing/game_icon.dart';
import '../../core/entities/hero_traits.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/item_tile.dart';
import '../../core/widgets/reward_tiles.dart';
import '../battle/battle_di.dart';
import '../heroes/gear_look.dart';
import '../heroes/heroes_di.dart';
import 'data/bag_codec.dart' as codec;
import 'domain/entities/bag.dart';

const bagSlice = codec.bagSlice;

final bagProvider = Provider<Bag>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(bagSlice))),
);

final rewardGranterProvider = Provider<RewardGranter>(
  (ref) => const RewardGranter(),
);

/// Đường duy nhất để quà đi vào túi người chơi.
class RewardGranter {
  const RewardGranter();

  /// Ghi vào [draft] để quà được lưu chung với việc sinh ra nó.
  void grant(SaveDraft draft, Reward reward) {
    if (!reward.resources.isEmpty) {
      draft.update(walletSlice, (wallet) => wallet + reward.resources);
    }
    if (reward.items.isNotEmpty || reward.shards.isNotEmpty) {
      draft.update(bagSlice, (bag) {
        var next = bag;
        for (final MapEntry(:key, :value) in reward.items.entries) {
          next = next.addItem(key, value);
        }
        for (final MapEntry(:key, :value) in reward.shards.entries) {
          next = next.addShards(key, value);
        }
        return next;
      });
    }
    if (reward.heroes.isNotEmpty) {
      draft.update(rosterSlice, (roster) => roster.recruit(reward.heroes));
    }
    if (reward.gear.isNotEmpty) {
      draft.update(armorySlice, (armory) => armory.add(reward.gear));
    }
  }
}

/// Đổi một phần quà thành các ô để vẽ.
final rewardTilesProvider = Provider<List<TileData> Function(Reward)>((ref) {
  final heroes = ref.watch(heroesProvider);
  final gearTypes = ref.watch(heroEconomyProvider).gearTypes;
  final art = ref.watch(heroArtProvider);
  return (reward) => [
    for (final entry in reward.resources.entries)
      (
        icon: GameIcon.of(entry.key),
        imagePath: null,
        name: AppStrings.resource(entry.key),
        quantity: formatCompact(entry.value),
        color: ItemTile.resourceColors[entry.key]!,
      ),
    for (final MapEntry(key: kind, value: count) in reward.items.entries)
      (
        icon: ItemLook.iconOf(kind),
        imagePath: null,
        name: AppStrings.item(kind),
        quantity: tileQuantity(count),
        color: ItemLook.colorOf(kind),
      ),
    for (final MapEntry(key: id, value: count) in reward.shards.entries)
      if (heroes[id] case final hero?)
        (
          icon: GameIcon.shard,
          imagePath: null,
          name: AppStrings.shardOf(hero.name),
          quantity: formatCompact(count),
          color: AppColors.rarity(hero.rarity),
        ),
    for (final id in reward.heroes)
      if (heroes[id] case final hero?)
        (
          icon: null,
          imagePath: art.faceOf(id, hero.role),
          name: hero.name,
          quantity: '',
          color: AppColors.faction(hero.faction),
        ),
    for (final id in reward.gear)
      if (gearTypes[id] case final type?)
        (
          icon: gearIcon(type.slot),
          imagePath: null,
          name: type.name,
          quantity: '',
          color: gearColor(type.quality),
        ),
  ];
});

/// Hình và màu của vật phẩm.
abstract final class ItemLook {
  static GameIcon iconOf(ItemKind kind) => switch (kind) {
    ItemKind.stageChest || ItemKind.gearChest => GameIcon.chest,
    ItemKind.blueprint => GameIcon.scroll,
    ItemKind.ssrShard => GameIcon.shard,
  };

  static Color colorOf(ItemKind kind) => switch (kind) {
    ItemKind.stageChest || ItemKind.blueprint => const Color(0xFF8A5A1E),
    ItemKind.gearChest => const Color(0xFF6F4C93),
    ItemKind.ssrShard => AppColors.rarity(Rarity.ssr),
  };
}
