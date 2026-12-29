import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_controller.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  const id = 'hoang_trung';
  const other = 'truong_phi';

  setUp(() async {
    rootBundle.clear();
    game = ProviderContainer(overrides: await testOverrides());
    addTearDown(game.dispose);
  });

  HeroesController heroes() => game.read(heroesControllerProvider);
  OwnedHero hero([String heroId = id]) => game.read(rosterProvider)[heroId]!;
  int power([String heroId = id]) =>
      game.read(rosterHeroProvider(heroId))!.power;
  int gold() => game.read(walletProvider)[GameResource.gold];

  void setWallet(ResourceBag wallet) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(walletSlice, wallet));

  void setHero(OwnedHero Function(OwnedHero hero) change) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) =>
            draft.update(rosterSlice, (roster) => roster.update(id, change)),
      );

  /// Bỏ kho cũ, thêm các món này; mã lần lượt từ 1.
  void setArmory(List<String> types) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(armorySlice, Armory.empty.add(types)));

  group('Trang bị', () {
    test('mặc, chuyển cho người khác rồi cởi ra', () {
      setArmory(['weapon_1']);
      final bare = power();
      heroes().equip(id, 1);
      expect(hero().gear, {GearSlot.weapon: 1});
      expect(power(), greaterThan(bare));

      heroes().equip(other, 1);
      expect(hero().gear, isEmpty);
      expect(power(), bare);
      expect(hero(other).gear, {GearSlot.weapon: 1});

      heroes().unequip(other, GearSlot.weapon);
      expect(game.read(rosterProvider).wornGear, isEmpty);
      expect(game.read(armoryProvider).items, hasLength(1));
    });

    test('mặc nhanh lấy món mạnh nhất còn rảnh, không lấy của người khác', () {
      setArmory(['weapon_1', 'weapon_3', 'weapon_2', 'boots_1']);
      heroes().equip(other, 2);
      expect(heroes().equipBest(id), 2);
      expect(hero().gear, {GearSlot.weapon: 3, GearSlot.boots: 4});
      expect(hero(other).gear, {GearSlot.weapon: 2});
      expect(heroes().equipBest(id), 0);
    });

    test('cường hóa trừ vàng, dừng ở mức tối đa', () {
      setArmory(['weapon_1']);
      heroes().equip(id, 1);
      final before = power();
      setWallet(ResourceBag({GameResource.gold: 399}));
      expect(heroes().enhance(1), isFalse);
      expect(gold(), 399);

      setWallet(ResourceBag({GameResource.gold: 400}));
      expect(heroes().enhance(1), isTrue);
      expect(gold(), 0);
      expect(power(), greaterThan(before));

      setWallet(ResourceBag({GameResource.gold: 99999999}));
      for (var i = 1; i < GearItem.maxLevel; i++) {
        expect(heroes().enhance(1), isTrue);
      }
      final left = gold();
      expect(heroes().enhance(1), isFalse);
      expect(gold(), left);
    });

    test('bán trả nửa vàng cường hóa, không bán món đang mặc', () {
      setArmory(['weapon_1', 'weapon_1']);
      heroes().equip(id, 1);
      setWallet(ResourceBag({GameResource.gold: 930}));
      heroes()
        ..enhance(2)
        ..enhance(2);
      expect(gold(), 0);
      // Bán 500, cộng một nửa của 400 + 530.
      expect(heroes().sell({1, 2}), 965);
      expect(gold(), 965);
      expect(game.read(armoryProvider).items.keys, [1]);
      expect(heroes().sell({2}), 0);
    });

    test('gợi ý bán chỉ gồm đồ rảnh từ phẩm Lam trở xuống', () {
      setArmory(['weapon_1', 'weapon_3', 'weapon_5', 'weapon_7']);
      heroes().equip(id, 1);
      final sellable = game
          .read(outfitterProvider)
          .sellable(game.read(armoryProvider), game.read(rosterProvider));
      expect([for (final entry in sellable) entry.item.id], [2]);
    });

    test('đang mặc món không còn trong kho thì coi như không mặc', () {
      setArmory([]);
      final bare = power();
      setHero((hero) => hero.copyWith(gear: {GearSlot.weapon: 99}));
      expect(power(), bare);
      setArmory(['weapon_1']);
      expect(heroes().equipBest(id), 1);
    });
  });

  group('Đột phá', () {
    test('cần chạm trần và đủ đồ, xong thì nâng được tiếp', () {
      final cost = game.read(heroEconomyProvider).breakthroughs.first.cost;
      setWallet(cost);
      expect(heroes().breakThrough(id), isFalse);

      setHero((hero) => hero.copyWith(level: 20));
      setWallet(ResourceBag({GameResource.gold: 1000000}));
      expect(heroes().breakThrough(id), isFalse);
      expect(gold(), 1000000);

      setWallet(cost);
      final before = power();
      expect(heroes().breakThrough(id), isTrue);
      expect(game.read(walletProvider).isEmpty, isTrue);
      expect(hero().levelCap, 30);
      expect(power(), greaterThan(before));
      expect(heroes().breakThrough(id), isFalse);
    });

    test('không vượt cấp 100 khi chưa qua hết độ khó Thường', () {
      setHero((hero) => hero.copyWith(level: 100, breakthrough: 8));
      setWallet(
        ResourceBag({
          for (final resource in GameResource.values) resource: 99999999,
        }),
      );
      expect(heroes().breakThrough(id), isFalse);
      expect(heroes().levelUp(id), 0);
    });
  });

  test('tăng bậc tốn 1, 1, 2, 2 bản trùng rồi dừng ở 5 sao', () {
    expect(heroes().starUp(id), isFalse);
    setHero((hero) => hero.copyWith(copies: 7));
    final left = <int>[];
    while (heroes().starUp(id)) {
      left.add(hero().copies);
    }
    expect(left, [6, 5, 3, 1]);
    expect(hero().stars, OwnedHero.maxStars);
  });

  group('Đọc lại tiến trình', () {
    test('ghi rồi đọc ra đúng như cũ', () {
      final roster = const Roster()
          .recruit([id, id, other])
          .update(
            id,
            (hero) => hero.copyWith(
              level: 25,
              stars: 3,
              breakthrough: 1,
              gear: {GearSlot.armor: 2},
            ),
          );
      final json = rosterSlice.encode(roster);
      expect(rosterSlice.encode(rosterSlice.decode(json)), json);

      final armory = Armory.empty.add(['weapon_1', 'armor_1']).enhance(2);
      final kept = armorySlice.encode(armory);
      expect(armorySlice.encode(armorySlice.decode(kept)), kept);
    });

    test('số vô lý thì lấy mặc định, mã đồ mới không trùng mã cũ', () {
      final broken = rosterSlice.decode({
        id: {'level': 999, 'stars': 9, 'breakthrough': -4, 'gear': 'hỏng'},
        other: 'hỏng',
      });
      expect(broken.owns(other), isFalse);
      expect(broken[id]!.level, 1);
      expect(broken[id]!.stars, 1);
      expect(broken[id]!.breakthrough, 0);
      expect(broken[id]!.gear, isEmpty);

      final armory = armorySlice.decode({
        'nextId': 1,
        'items': [
          {'id': 7, 'type': 'weapon_1', 'level': 99},
          {'id': 'hỏng'},
        ],
      });
      expect(armory.items[7]!.level, 0);
      expect(armory.add(['armor_1']).items.keys, [7, 8]);
    });
  });
}
