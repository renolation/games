import '../balance.dart';
import 'stat_type.dart';
import 'tier.dart';

enum ItemType { bread, chili, flipFlops, conicalHat, milkCoffee, magnet }

/// Số liệu gốc của một loại đồ ở Bậc I.
class ItemSpec {
  const ItemSpec({
    required this.bonus,
    required this.price,
    this.penalty = const {},
  });

  final Map<StatType, double> bonus;

  /// Điểm trừ, ghi bằng số âm. Không đổi theo bậc.
  final Map<StatType, double> penalty;
  final int price;
}

class Item {
  const Item(this.type, [this.tier = Tier.one]);

  final ItemType type;
  final Tier tier;

  ItemSpec get spec => Balance.items[type]!;
  int get price => (spec.price * Balance.tierPrice[tier]!).round();

  Map<StatType, double> get stats => {
    for (final MapEntry(key: stat, value: amount) in spec.bonus.entries)
      stat: amount * Balance.tierPower[tier]!,
    ...spec.penalty,
  };

  @override
  bool operator ==(Object other) =>
      other is Item && other.type == type && other.tier == tier;

  @override
  int get hashCode => Object.hash(type, tier);

  @override
  String toString() => 'Item(${type.name}, ${tier.name})';
}
