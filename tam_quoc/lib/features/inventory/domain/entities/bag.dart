import '../../../../core/entities/reward.dart';

/// Vật phẩm và mảnh tướng trong túi.
class Bag {
  const Bag({this.items = const {}, this.shards = const {}});

  static const empty = Bag();

  final Map<ItemKind, int> items;

  /// Số mảnh theo mã tướng.
  final Map<String, int> shards;

  int countOf(ItemKind kind) => items[kind] ?? 0;
  int shardsOf(String heroId) => shards[heroId] ?? 0;

  Bag addItem(ItemKind kind, int amount) =>
      Bag(items: _change(items, kind, amount), shards: shards);

  Bag addShards(String heroId, int amount) =>
      Bag(items: items, shards: _change(shards, heroId, amount));

  static Map<K, int> _change<K>(Map<K, int> counts, K key, int amount) {
    final next = (counts[key] ?? 0) + amount;
    if (next < 0) throw StateError('Not enough $key in bag');
    return {...counts, key: next}..removeWhere((_, count) => count == 0);
  }
}
