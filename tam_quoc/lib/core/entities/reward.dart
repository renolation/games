import '../utils/json_reader.dart';
import 'resource_bag.dart';

/// Vật phẩm đếm được trong túi. Tên enum được ghi vào file lưu nên không đổi
/// tên khi đã phát hành.
enum ItemKind { stageChest, gearChest, blueprint, ssrShard }

/// Một phần quà bất kỳ: tài nguyên, vật phẩm, mảnh tướng, tướng, trang bị.
class Reward {
  const Reward({
    this.resources = ResourceBag.empty,
    this.items = const {},
    this.shards = const {},
    this.heroes = const [],
    this.gear = const [],
  });

  static const none = Reward();

  final ResourceBag resources;
  final Map<ItemKind, int> items;

  /// Số mảnh theo mã tướng.
  final Map<String, int> shards;

  /// Mã tướng; tướng đã có thì thành bản trùng để tăng bậc.
  final List<String> heroes;

  /// Mã loại trang bị.
  final List<String> gear;

  bool get isEmpty =>
      resources.isEmpty &&
      items.isEmpty &&
      shards.isEmpty &&
      heroes.isEmpty &&
      gear.isEmpty;

  /// Chỉ phần vàng, ngọc và các tài nguyên khác.
  Reward get resourcesOnly => Reward(resources: resources);

  Reward operator +(Reward other) => Reward(
    resources: resources + other.resources,
    items: _sum(items, other.items),
    shards: _sum(shards, other.shards),
    heroes: [...heroes, ...other.heroes],
    gear: [...gear, ...other.gear],
  );

  /// Phần quà này nhân [count] lần; 0 là không có gì.
  Reward times(int count) =>
      [for (var i = 0; i < count; i++) this].fold(none, (a, b) => a + b);

  static Map<K, int> _sum<K>(Map<K, int> a, Map<K, int> b) => {
    ...a,
    for (final MapEntry(:key, :value) in b.entries) key: (a[key] ?? 0) + value,
  };

  Map<String, Object?> toJson() => {
    ...resources.toJson(),
    for (final MapEntry(:key, :value) in items.entries) key.name: value,
    if (shards.isNotEmpty) 'shards': shards,
    if (heroes.isNotEmpty) 'heroes': heroes,
    if (gear.isNotEmpty) 'gear': gear,
  };

  static Reward fromJson(Map<String, Object?> json) => Reward(
    resources: ResourceBag.fromJson(json),
    items: {
      for (final kind in ItemKind.values)
        if (json.readInt(kind.name) case final count when count > 0)
          kind: count,
    },
    shards: json.readObject('shards').readCounts(),
    heroes: json.readList<String>('heroes'),
    gear: json.readList<String>('gear'),
  );
}
