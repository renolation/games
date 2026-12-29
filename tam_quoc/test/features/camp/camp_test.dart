import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/camp/camp_di.dart';
import 'package:tam_quoc/features/camp/domain/entities/camp.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/domain/entities/bag.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 10, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 11);
  });

  CampController camp() => game.read(campControllerProvider);
  int level(Building building) => game.read(campProvider).levelOf(building);
  void setWallet(Map<GameResource, int> amounts) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(walletSlice, ResourceBag(amounts)));
  void pass(Duration time) {
    now = now.add(time);
    camp().settle();
  }

  test('lần xây đầu xong ngay, lần sau phải đợi và chỉ một việc một lúc', () {
    setWallet({GameResource.gold: 1000000});
    expect(camp().build(Building.barracks), BuildResult.finished);
    expect(level(Building.barracks), 2);
    expect(camp().build(Building.forge), BuildResult.started);
    expect(camp().build(Building.shop), BuildResult.notReady);
    expect(level(Building.forge), 1);
    pass(const Duration(seconds: 59));
    expect(level(Building.forge), 1);
    pass(const Duration(seconds: 1));
    expect(level(Building.forge), 2);
    expect(game.read(campProvider).work, isNull);
  });

  test('Đại Sảnh chặn các công trình khác, ải và Lò Rèn chặn Đại Sảnh', () {
    setWallet({GameResource.gold: 1000000});
    camp().build(Building.barracks);
    expect(camp().build(Building.barracks), BuildResult.notReady);
    expect(camp().build(Building.hall), BuildResult.notReady);
    camp().build(Building.forge);
    pass(const Duration(hours: 1));
    expect(camp().build(Building.hall), BuildResult.notReady);
    clearStages(game, 12);
    expect(camp().build(Building.hall), BuildResult.started);
  });

  test('thiếu vàng thì không xây và không mất gì', () {
    setWallet({GameResource.gold: 5999});
    expect(camp().build(Building.shop), BuildResult.notEnough);
    expect(game.read(walletProvider)[GameResource.gold], 5999);
    expect(level(Building.shop), 1);
  });

  test('chỉnh giờ lùi thì đợi lại từ đầu, không đợi lâu hơn', () {
    setWallet({GameResource.gold: 1000000});
    camp()
      ..build(Building.barracks)
      ..build(Building.forge);
    pass(const Duration(days: -365));
    expect(game.read(campProvider).work!.left(now), const Duration(minutes: 1));
    pass(const Duration(minutes: 1));
    expect(level(Building.forge), 2);
  });

  test('Luyện Binh Trường và Đại Sảnh tăng thu nhập treo máy', () {
    clearStages(game, 10);
    expect(game.read(idleBoostProvider), (gold: 1, exp: 1));
    clearStages(game, 11);
    expect(game.read(idleBoostProvider), (gold: 1.05, exp: 1));
    setWallet({GameResource.gold: 1000000});
    camp().build(Building.barracks);
    expect(game.read(idleBoostProvider), (gold: 1.05, exp: 1.05));
  });

  test('lưu rồi đọc lại vẫn còn việc đang xây', () {
    setWallet({GameResource.gold: 1000000});
    camp()
      ..build(Building.barracks)
      ..build(Building.forge);
    final again = campSlice.decode(campSlice.encode(game.read(campProvider)));
    expect(again.levelOf(Building.barracks), 2);
    expect(again.hasBuilt, isTrue);
    expect(again.work!.building, Building.forge);
    expect(again.work!.left(now), const Duration(minutes: 1));
  });

  group('Lò Rèn', () {
    GearType type(String id) => game.read(heroEconomyProvider).gearTypes[id]!;
    void giveBlueprints(int count) => game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) =>
              draft.write(bagSlice, Bag(items: {ItemKind.blueprint: count})),
        );

    test('rèn trừ đúng nguyên liệu và cho đúng món', () {
      final sword = type('weapon_1');
      setWallet({GameResource.gold: sword.gold, GameResource.ember: 5});
      expect(camp().forge(sword), ForgeResult.noBlueprints);
      giveBlueprints(1);
      expect(camp().forge(sword), ForgeResult.done);
      expect(game.read(armoryProvider).items.values.single.typeId, 'weapon_1');
      expect(game.read(walletProvider)[GameResource.gold], 0);
      expect(game.read(walletProvider)[GameResource.ember], 5 - sword.ember);
      expect(game.read(bagProvider).countOf(ItemKind.blueprint), 0);
      giveBlueprints(1);
      expect(camp().forge(sword), ForgeResult.notEnough);
    });

    test('lò thấp thì không rèn được phẩm cao', () {
      setWallet({GameResource.gold: 1000000, GameResource.ember: 1000});
      giveBlueprints(50);
      expect(camp().canForge(type('weapon_1')), isTrue);
      expect(camp().canForge(type('weapon_3')), isFalse);
      expect(camp().forge(type('weapon_3')), ForgeResult.notEnough);
      expect(game.read(armoryProvider).items, isEmpty);
    });
  });

  group('Cửa Hàng', () {
    test('mỗi món một lần mỗi ngày, sang ngày bán lại', () {
      setWallet({GameResource.gold: 100000});
      final offer = game.read(shopShelvesProvider)[0][0];
      expect(camp().buy(offer), isTrue);
      expect(camp().buy(offer), isFalse);
      expect(game.read(walletProvider)[GameResource.gold], 98000);
      expect(game.read(walletProvider)[GameResource.exp], 500);
      now = now.add(const Duration(days: 1));
      game.invalidate(todayProvider);
      expect(camp().buy(game.read(shopShelvesProvider)[0][0]), isTrue);
    });

    test('kệ mảnh tướng giữ nguyên trong ngày và đổi theo ngày', () {
      List<String> ids() => [
        for (final offer in game.read(shopShelvesProvider)[2])
          offer.reward.shards.keys.single,
      ];
      final heroes = game.read(heroesProvider);
      final days = <String>{};
      for (var day = 0; day < 20; day++) {
        now = DateTime(2027, 2, 1 + day, 9);
        game.invalidate(todayProvider);
        expect(ids().toSet(), hasLength(6));
        expect(ids().every(heroes.containsKey), isTrue);
        days.add(ids().join());
      }
      expect(days.length, greaterThan(15));
    });

    test('lên cấp thì rẻ hơn', () {
      setWallet({GameResource.gold: 1000000});
      camp().build(Building.shop);
      expect(
        game.read(shopShelvesProvider)[0][0].price[GameResource.gold],
        1960,
      );
    });

    test('thiếu tiền thì không mua được', () {
      setWallet({});
      final offer = game.read(shopShelvesProvider)[1][0];
      expect(camp().buy(offer), isFalse);
      expect(game.read(isSoldProvider(offer.key)), isFalse);
    });
  });
}
