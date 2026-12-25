import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/item.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/loadout.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_wallet.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/shop.dart';

void main() {
  const rich = RunWallet(gems: 1000);
  final loadout = Loadout(weapons: const [Weapon(WeaponType.pistol)]);
  Shop open({int seed = 1, int wave = 1, Shop? previous}) =>
      Shop.open(Random(seed), clearedWave: wave, previous: previous);

  test('has four offers, about half of them weapons', () {
    var weapons = 0;
    for (var seed = 0; seed < 1000; seed++) {
      final offers = open(seed: seed).offers;
      expect(offers, hasLength(4));
      weapons += offers.whereType<WeaponOffer>().length;
    }
    expect(weapons / 4000, closeTo(0.5, 0.05));
  });

  test('early shops sell tier one only; every product can show up', () {
    final weapons = <WeaponType>{};
    final items = <ItemType>{};
    for (var seed = 0; seed < 300; seed++) {
      for (final offer in open(seed: seed, wave: 2).offers) {
        switch (offer!) {
          case WeaponOffer(:final weapon):
            expect(weapon.tier, Tier.one);
            weapons.add(weapon.type);
          case ItemOffer(:final item):
            expect(item.tier, Tier.one);
            items.add(item.type);
        }
      }
    }
    expect(weapons, WeaponType.values.toSet());
    expect(items, ItemType.values.toSet());
  });

  test('buying takes the gems, the slot and equips the product', () {
    final shop = open();
    final offer = shop.offers[0]!;
    final result = shop.buy(0, wallet: rich, loadout: loadout)!;
    expect(result.wallet.gems, 1000 - offer.price);
    expect(result.shop.offers[0], isNull);
    expect(
      result.loadout.weapons.length + result.loadout.items.length,
      loadout.weapons.length + 1,
    );
    expect(result.shop.buy(0, wallet: rich, loadout: loadout), isNull);
    expect(result.shop.toggleHeld(0), isNull);
  });

  test('cannot buy one gem short', () {
    final shop = open();
    final price = shop.offers[0]!.price;
    Object? buyWith(int gems) => shop.buy(
      0,
      wallet: RunWallet(gems: gems),
      loadout: loadout,
    );
    expect(buyWith(price - 1), isNull);
    expect(buyWith(price), isNotNull);
  });

  test('a weapon that does not fit is not paid for', () {
    final full = Loadout(
      weapons: List.filled(6, const Weapon(WeaponType.pistol, Tier.four)),
    );
    var seed = 0;
    while (open(seed: seed).offers[0] is! WeaponOffer) {
      seed++;
    }
    expect(open(seed: seed).buy(0, wallet: rich, loadout: full), isNull);
  });

  test('held offers survive rerolls and the next shop', () {
    var shop = open().toggleHeld(2)!;
    final held = shop.offers[2];
    expect(held!.isHeld, isTrue);
    shop = shop.reroll(Random(5), rich)!.shop;
    expect(shop.offers[2], same(held));
    shop = open(seed: 9, wave: 2, previous: shop);
    expect(shop.offers[2], same(held));
    expect(shop.toggleHeld(2)!.offers[2]!.isHeld, isFalse);
  });

  test('a sold slot is filled again by a reroll', () {
    final bought = open().buy(0, wallet: rich, loadout: loadout)!.shop;
    expect(bought.reroll(Random(3), rich)!.shop.offers, isNot(contains(null)));
  });

  test('reroll costs 7, then 4 more each time, and resets next shop', () {
    var shop = open();
    var wallet = const RunWallet(gems: 20);
    for (final price in [7, 11]) {
      expect(shop.rerollPrice, price);
      (:shop, :wallet) = shop.reroll(Random(1), wallet)!;
    }
    expect((shop.rerollPrice, wallet.gems), (15, 2));
    expect(shop.reroll(Random(1), wallet), isNull);
    expect(open(wave: 2, previous: shop).rerollPrice, 7);
  });

  test('video rerolls are free and do not raise the gem price', () {
    var shop = open().reroll(Random(1), rich)!.shop;
    for (var i = 0; i < 3; i++) {
      shop = shop.rerollFree(Random(i))!;
    }
    expect(shop.rerollPrice, 11);
  });

  test('nothing to reroll when every offer is held', () {
    var shop = open();
    for (var slot = 0; slot < 4; slot++) {
      shop = shop.toggleHeld(slot)!;
    }
    expect(shop.canReroll, isFalse);
    expect(shop.reroll(Random(1), rich), isNull);
    expect(shop.rerollFree(Random(1)), isNull);
  });

  test('selling pays half and refuses the last weapon', () {
    const wallet = RunWallet(gems: 3);
    expect(sellWeapon(0, wallet: wallet, loadout: loadout), isNull);
    final two = loadout.addWeapon(const Weapon(WeaponType.lightningStaff))!;
    final sold = sellWeapon(1, wallet: wallet, loadout: two)!;
    expect(sold.wallet.gems, 21);
    expect(sold.wallet.xp, 0);
    expect(sold.loadout.weapons, loadout.weapons);
  });
}
