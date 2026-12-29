import '../../../../core/entities/resource_bag.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/random/game_random.dart';
import '../../../../core/time/game_day.dart';

/// Một món trên kệ. [key] dùng để nhớ món đã mua trong ngày.
class ShopOffer {
  const ShopOffer({
    required this.key,
    required this.reward,
    required this.price,
  });

  final String key;
  final Reward reward;
  final ResourceBag price;
}

/// Một kệ mảnh tướng: mỗi ngày bày [count] tướng lấy từ [heroes].
typedef ShardShelf = ({
  List<String> heroes,
  int count,
  int amount,
  ResourceBag price,
});

/// Hàng trong Cửa Hàng. Kệ thường cố định, kệ mảnh tướng đổi theo ngày.
class ShopStock {
  const ShopStock({required this.shelves, required this.shardShelves});

  final List<List<ShopOffer>> shelves;
  final List<ShardShelf> shardShelves;

  /// Các kệ của ngày [day], đã bớt giá [discount] phần trăm.
  List<List<ShopOffer>> on(GameDay day, {int discount = 0}) => [
    for (final shelf in shelves)
      [for (final offer in shelf) _discounted(offer, discount)],
    [for (final offer in _shardsOn(day)) _discounted(offer, discount)],
  ];

  Iterable<ShopOffer> _shardsOn(GameDay day) sync* {
    final random = GameRandom(day.number);
    for (final shelf in shardShelves) {
      final heroes = [...shelf.heroes];
      for (var i = 0; i < shelf.count; i++) {
        final id = heroes.removeAt(random.nextInt(heroes.length));
        yield ShopOffer(
          key: 'shard.$id',
          reward: Reward(shards: {id: shelf.amount}),
          price: shelf.price,
        );
      }
    }
  }

  static ShopOffer _discounted(ShopOffer offer, int discount) => ShopOffer(
    key: offer.key,
    reward: offer.reward,
    price: ResourceBag({
      for (final MapEntry(:key, :value) in offer.price.entries)
        key: value * (100 - discount) ~/ 100,
    }),
  );
}
