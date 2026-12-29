import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/domain/entities/bag.dart';
import 'package:tam_quoc/features/inventory/inventory_controller.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;

  setUp(() async {
    rootBundle.clear();
    game = ProviderContainer(overrides: await testOverrides());
    addTearDown(game.dispose);
  });

  InventoryController inventory() => game.read(inventoryControllerProvider);
  Bag bag() => game.read(bagProvider);
  void setBag(Bag bag) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(bagSlice, bag));

  test('tỉ lệ rương đúng như trong dữ liệu', () {
    const count = 100000;
    final reward = game
        .read(chestOpenerProvider)
        .open(
          ItemKind.stageChest,
          count,
          chapter: 1,
          idleGain: (_) => Reward.none,
          random: GameRandom(7),
        );
    void near(num got, double chance) =>
        expect(got / count, closeTo(chance, 0.01));
    near(reward.resources[GameResource.breakthroughPill], 0.6);
    near(reward.resources[GameResource.ember], 0.4);
    near(reward.items[ItemKind.blueprint]!, 0.15);
    near(reward.gear.length, 0.2);
    near(reward.shards.values.fold(0, (a, b) => a + b), 0.24);

    final heroes = game.read(heroesProvider);
    final ssr = reward.shards.entries
        .where((entry) => heroes[entry.key]!.rarity == Rarity.ssr)
        .fold(0, (sum, entry) => sum + entry.value);
    near(ssr, 0.024);
    // Chương 1 chỉ rơi hai loại đầu của mỗi ô.
    expect(
      reward.gear.every((id) => id.endsWith('_1') || id.endsWith('_2')),
      isTrue,
    );
  });

  test('mở rương trừ đúng số và quà vào túi cùng lúc', () {
    expect(inventory().openChests(ItemKind.gearChest, 1), isNull);
    setBag(const Bag(items: {ItemKind.gearChest: 3}));
    expect(inventory().openChests(ItemKind.gearChest, 4), isNull);
    expect(inventory().openChests(ItemKind.gearChest, 0), isNull);
    final before = game.read(armoryProvider).items.length;
    final reward = inventory().openChests(ItemKind.gearChest, 2)!;
    expect(reward.gear, hasLength(2));
    expect(bag().countOf(ItemKind.gearChest), 1);
    expect(game.read(armoryProvider).items, hasLength(before + 2));
  });

  test('ghép đủ mảnh thành tướng, có rồi thì thành bản trùng', () {
    // Quan Vũ bậc SSR cần 40 mảnh.
    setBag(const Bag(shards: {'quan_vu': 39}));
    expect(inventory().merge('quan_vu'), isFalse);
    expect(game.read(rosterProvider).owns('quan_vu'), isFalse);

    setBag(const Bag(shards: {'quan_vu': 85}));
    expect(game.read(hasBagTodoProvider), isTrue);
    expect(inventory().merge('quan_vu'), isTrue);
    expect(inventory().merge('quan_vu'), isTrue);
    expect(inventory().merge('quan_vu'), isFalse);
    expect(bag().shardsOf('quan_vu'), 5);
    expect(game.read(rosterProvider)['quan_vu']!.copies, 1);
  });

  test('mảnh tự chọn chỉ bù vừa đủ và chỉ cho tướng SSR', () {
    setBag(const Bag(items: {ItemKind.ssrShard: 20}, shards: {'quan_vu': 30}));
    inventory().useWildShards('truong_phi');
    expect(bag().countOf(ItemKind.ssrShard), 20);
    inventory().useWildShards('quan_vu');
    expect(bag().shardsOf('quan_vu'), 40);
    expect(bag().countOf(ItemKind.ssrShard), 10);
    inventory().useWildShards('quan_vu');
    expect(bag().countOf(ItemKind.ssrShard), 10);
  });

  test('túi ghi rồi đọc ra đúng như cũ', () {
    const bag = Bag(
      items: {ItemKind.stageChest: 2, ItemKind.blueprint: 5},
      shards: {'quan_vu': 12},
    );
    final json = bagSlice.encode(bag);
    expect(bagSlice.encode(bagSlice.decode(json)), json);
    expect(bagSlice.decode({'items': 'hỏng', 'shards': 3}).items, isEmpty);
  });
}
