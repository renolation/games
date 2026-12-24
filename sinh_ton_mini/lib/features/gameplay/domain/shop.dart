import 'dart:math';

import 'balance.dart';
import 'entities/item.dart';
import 'entities/loadout.dart';
import 'entities/run_wallet.dart';
import 'entities/weapon.dart';
import 'tier_odds.dart';

/// Một ô hàng: vũ khí hoặc đồ.
sealed class ShopOffer {
  const ShopOffer({required this.isHeld});

  /// Món được giữ không mất khi đổi hàng và còn lại ở cửa hàng lần sau.
  final bool isHeld;

  int get price;

  ShopOffer withHeld(bool isHeld);

  /// Trả về null khi người chơi không nhận được món này.
  Loadout? addTo(Loadout loadout);

  static ShopOffer roll(Random random, {required int clearedWave}) {
    final isWeapon = random.nextInt(100) < Balance.shopWeaponPercent;
    final tier = TierOdds.forClearedWave(clearedWave).roll(random);
    T pick<T>(List<T> values) => values[random.nextInt(values.length)];
    return isWeapon
        ? WeaponOffer(Weapon(pick(WeaponType.values), tier))
        : ItemOffer(Item(pick(ItemType.values), tier));
  }
}

class WeaponOffer extends ShopOffer {
  const WeaponOffer(this.weapon, {super.isHeld = false});

  final Weapon weapon;

  @override
  int get price => weapon.price;

  @override
  WeaponOffer withHeld(bool isHeld) => WeaponOffer(weapon, isHeld: isHeld);

  @override
  Loadout? addTo(Loadout loadout) => loadout.addWeapon(weapon);
}

class ItemOffer extends ShopOffer {
  const ItemOffer(this.item, {super.isHeld = false});

  final Item item;

  @override
  int get price => item.price;

  @override
  ItemOffer withHeld(bool isHeld) => ItemOffer(item, isHeld: isHeld);

  @override
  Loadout? addTo(Loadout loadout) => loadout.addItem(item);
}

/// Một lần vào cửa hàng. Bất biến; thao tác không hợp lệ trả về null.
class Shop {
  Shop._({
    required this.clearedWave,
    required List<ShopOffer?> offers,
    required this.rerollPrice,
  }) : offers = List.unmodifiable(offers);

  /// Mở cửa hàng sau khi xong [clearedWave]. Món được giữ ở [previous] còn
  /// nguyên ô cũ; giá đổi hàng về lại mức đầu.
  factory Shop.open(Random random, {required int clearedWave, Shop? previous}) {
    final old =
        previous?.offers ?? List<ShopOffer?>.filled(Balance.shopSlots, null);
    return Shop._(
      clearedWave: clearedWave,
      offers: _refill(random, old, clearedWave),
      rerollPrice: Balance.rerollPriceStart,
    );
  }

  final int clearedWave;

  /// Ô null là món đã mua.
  final List<ShopOffer?> offers;
  final int rerollPrice;

  /// Giữ hết mọi ô thì đổi hàng không ra gì mới.
  bool get canReroll => offers.any((offer) => offer == null || !offer.isHeld);

  Shop? toggleHeld(int slot) => switch (offers[slot]) {
    final offer? => _withOffer(slot, offer.withHeld(!offer.isHeld)),
    null => null,
  };

  ({Shop shop, RunWallet wallet, Loadout loadout})? buy(
    int slot, {
    required RunWallet wallet,
    required Loadout loadout,
  }) {
    final offer = offers[slot];
    if (offer == null) return null;
    final paid = wallet.spend(offer.price);
    final equipped = offer.addTo(loadout);
    if (paid == null || equipped == null) return null;
    return (shop: _withOffer(slot, null), wallet: paid, loadout: equipped);
  }

  ({Shop shop, RunWallet wallet})? reroll(Random random, RunWallet wallet) {
    final paid = wallet.spend(rerollPrice);
    if (paid == null || !canReroll) return null;
    return (
      shop: _rerolled(random, rerollPrice + Balance.rerollPriceStep),
      wallet: paid,
    );
  }

  /// Đổi bằng video: miễn phí và không làm tăng giá đổi bằng ngọc.
  Shop? rerollFree(Random random) =>
      canReroll ? _rerolled(random, rerollPrice) : null;

  Shop _rerolled(Random random, int nextPrice) => Shop._(
    clearedWave: clearedWave,
    offers: _refill(random, offers, clearedWave),
    rerollPrice: nextPrice,
  );

  Shop _withOffer(int slot, ShopOffer? offer) => Shop._(
    clearedWave: clearedWave,
    offers: [...offers]..[slot] = offer,
    rerollPrice: rerollPrice,
  );

  static List<ShopOffer?> _refill(
    Random random,
    List<ShopOffer?> offers,
    int clearedWave,
  ) => [
    for (final offer in offers)
      offer != null && offer.isHeld
          ? offer
          : ShopOffer.roll(random, clearedWave: clearedWave),
  ];
}

/// Bán món ở [index], hoặc null khi đó là món cuối cùng.
({RunWallet wallet, Loadout loadout})? sellWeapon(
  int index, {
  required RunWallet wallet,
  required Loadout loadout,
}) {
  final left = loadout.removeWeaponAt(index);
  if (left == null) return null;
  return (
    wallet: wallet.addMoney(loadout.weapons[index].sellPrice),
    loadout: left,
  );
}
