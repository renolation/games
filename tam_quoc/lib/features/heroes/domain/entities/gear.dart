import '../../../../core/entities/gear_traits.dart';
import '../../../battle/domain/entities/hero_stats.dart';

export '../../../../core/entities/gear_traits.dart';

/// Một loại trang bị trong dữ liệu game.
class GearType {
  const GearType({
    required this.id,
    required this.slot,
    required this.name,
    required this.quality,
    required this.power,
    required this.ember,
    required this.blueprints,
    required this.gold,
    required this.sellGold,
  });

  final String id;
  final GearSlot slot;
  final String name;
  final GearQuality quality;

  /// Chỉ số cộng thêm khi chưa cường hóa.
  final int power;

  /// Nguyên liệu để rèn.
  final int ember;
  final int blueprints;
  final int gold;
  final int sellGold;

  static const _perLevel = 0.1;

  /// Giày cộng tốc độ, cường hóa không tăng để thứ tự đánh không bị lệch xa.
  int powerAt(int level) => slot == GearSlot.boots
      ? power
      : (power * (1 + _perLevel * level)).round();

  HeroStats statsAt(int level) {
    final value = powerAt(level);
    return HeroStats(
      health: slot == GearSlot.headgear ? value : 0,
      attack: slot == GearSlot.weapon ? value : 0,
      defense: slot == GearSlot.armor ? value : 0,
      speed: slot == GearSlot.boots ? value : 0,
    );
  }
}

/// Một món người chơi đang có.
class GearItem {
  const GearItem({required this.id, required this.typeId, this.level = 0});

  static const maxLevel = 20;

  final int id;
  final String typeId;
  final int level;
}

/// Kho trang bị, gồm cả món đang mặc.
class Armory {
  const Armory({this.items = const {}, this.nextId = 1});

  static const empty = Armory();

  final Map<int, GearItem> items;
  final int nextId;

  Armory add(Iterable<String> typeIds) {
    final next = {...items};
    var id = nextId;
    for (final typeId in typeIds) {
      next[id] = GearItem(id: id, typeId: typeId);
      id++;
    }
    return Armory(items: next, nextId: id);
  }

  Armory remove(Iterable<int> ids) => Armory(
    items: {...items}..removeWhere((id, _) => ids.contains(id)),
    nextId: nextId,
  );

  Armory enhance(int id) {
    final item = items[id]!;
    return Armory(
      items: {
        ...items,
        id: GearItem(id: id, typeId: item.typeId, level: item.level + 1),
      },
      nextId: nextId,
    );
  }
}
