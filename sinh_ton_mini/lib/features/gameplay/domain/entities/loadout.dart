import '../balance.dart';
import 'character_bonus.dart';
import 'combat_stats.dart';
import 'item.dart';
import 'stat_type.dart';
import 'upgrade_card.dart';
import 'weapon.dart';

/// Mọi thứ người chơi mang trong ván và làm thay đổi chỉ số. Bất biến; thao tác
/// không hợp lệ trả về null.
class Loadout {
  Loadout({
    required List<Weapon> weapons,
    this.character = const CharacterBonus(),
    List<Item> items = const [],
    List<UpgradeCard> upgrades = const [],
    this.permanentHpLevel = 0,
    this.permanentDamageLevel = 0,
  }) : weapons = List.unmodifiable(weapons),
       items = List.unmodifiable(items),
       upgrades = List.unmodifiable(upgrades);

  final CharacterBonus character;
  final List<Weapon> weapons;
  final List<Item> items;
  final List<UpgradeCard> upgrades;
  final int permanentHpLevel;
  final int permanentDamageLevel;

  late final CombatStats stats = _computeStats();

  bool get isFull => weapons.length >= Balance.weaponSlots;

  int countOf(WeaponGroup group) =>
      weapons.where((weapon) => weapon.spec.group == group).length;

  /// Mức thưởng bộ đang có của [group], hoặc 0 khi chưa đủ món.
  double setBonus(WeaponGroup group) {
    final count = countOf(group);
    var bonus = 0.0;
    for (final MapEntry(key: needed, value: amount)
        in Balance.setBonuses[group]!.entries) {
      if (count >= needed) bonus = amount;
    }
    return bonus;
  }

  Loadout addUpgrade(UpgradeCard card) =>
      _copyWith(upgrades: [...upgrades, card]);

  Loadout addItem(Item item) => _copyWith(items: [...items, item]);

  /// Đủ ô thì chỉ nhận được khi có món giống hệt để ghép ngay.
  Loadout? addWeapon(Weapon weapon) {
    if (!isFull) return _copyWith(weapons: [...weapons, weapon]);
    final match = weapons.indexOf(weapon);
    final merged = weapon.merged;
    if (match < 0 || merged == null) return null;
    return _copyWith(weapons: [...weapons]..[match] = merged);
  }

  /// Ghép món ở [index] với một món giống hệt khác.
  Loadout? mergeAt(int index) {
    final weapon = weapons[index];
    final merged = weapon.merged;
    if (merged == null) return null;
    for (var other = 0; other < weapons.length; other++) {
      if (other == index || weapons[other] != weapon) continue;
      return _copyWith(
        weapons: ([...weapons]..[index] = merged)..removeAt(other),
      );
    }
    return null;
  }

  /// Không bỏ được món cuối cùng.
  Loadout? removeWeaponAt(int index) => weapons.length <= 1
      ? null
      : _copyWith(weapons: [...weapons]..removeAt(index));

  CombatStats _computeStats() {
    final totals = <StatType, double>{};
    void add(StatType stat, double amount) =>
        totals[stat] = (totals[stat] ?? 0) + amount;

    character.stats.forEach(add);
    add(
      StatType.maxHp,
      (permanentHpLevel * Balance.permanentHpPerLevel).toDouble(),
    );
    add(
      StatType.damage,
      permanentDamageLevel * Balance.permanentDamagePercentPerLevel,
    );
    for (final card in upgrades) {
      add(card.stat, card.amount);
    }
    for (final item in items) {
      item.stats.forEach(add);
    }
    add(StatType.range, setBonus(WeaponGroup.gun));
    add(StatType.crit, setBonus(WeaponGroup.thrown));
    add(StatType.armor, setBonus(WeaponGroup.melee));
    return CombatStats(
      totals: totals,
      groupDamage: {
        ...character.groupDamage,
        WeaponGroup.magic:
            (character.groupDamage[WeaponGroup.magic] ?? 0) +
            setBonus(WeaponGroup.magic),
      },
    );
  }

  Loadout _copyWith({
    List<Weapon>? weapons,
    List<Item>? items,
    List<UpgradeCard>? upgrades,
  }) => Loadout(
    character: character,
    weapons: weapons ?? this.weapons,
    items: items ?? this.items,
    upgrades: upgrades ?? this.upgrades,
    permanentHpLevel: permanentHpLevel,
    permanentDamageLevel: permanentDamageLevel,
  );
}
