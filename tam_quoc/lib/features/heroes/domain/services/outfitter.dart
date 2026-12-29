import '../entities/gear.dart';
import '../entities/roster.dart';

/// Một món cùng loại của nó và người đang mặc.
typedef GearEntry = ({GearItem item, GearType type, String? wearer});

/// Chọn đồ cho tướng từ kho.
class Outfitter {
  const Outfitter(this.types);

  final Map<String, GearType> types;

  /// Mọi món của một ô (hoặc mọi ô), mạnh nhất đứng đầu.
  List<GearEntry> entries(Armory armory, Roster roster, [GearSlot? slot]) {
    final wearers = {
      for (final MapEntry(key: heroId, value: hero) in roster.heroes.entries)
        for (final id in hero.gear.values) id: heroId,
    };
    return [
      for (final item in armory.items.values)
        if (types[item.typeId] case final type?
            when slot == null || type.slot == slot)
          (item: item, type: type, wearer: wearers[item.id]),
    ]..sort(_byPower);
  }

  static int _byPower(GearEntry a, GearEntry b) {
    final byPower = b.type.powerAt(b.item.level) - a.type.powerAt(a.item.level);
    if (byPower != 0) return byPower;
    final byQuality = b.type.quality.index - a.type.quality.index;
    return byQuality != 0 ? byQuality : a.item.id - b.item.id;
  }

  /// Món tốt nhất cho từng ô mà không lấy của người khác. Chỉ gồm các ô cần
  /// đổi.
  Map<GearSlot, int> upgradesFor(String heroId, Armory armory, Roster roster) {
    final worn = roster[heroId]!.gear;
    final upgrades = <GearSlot, int>{};
    for (final entry in entries(armory, roster)) {
      if (entry.wearer != null && entry.wearer != heroId) continue;
      upgrades.putIfAbsent(entry.type.slot, () => entry.item.id);
    }
    return upgrades..removeWhere((slot, id) => worn[slot] == id);
  }

  /// Đồ thừa bán được: không ai mặc và phẩm Lam trở xuống.
  List<GearEntry> sellable(Armory armory, Roster roster) => [
    for (final entry in entries(armory, roster).reversed)
      if (entry.wearer == null &&
          entry.type.quality.index <= GearQuality.blue.index)
        entry,
  ];
}
