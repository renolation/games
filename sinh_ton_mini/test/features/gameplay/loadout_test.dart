import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/combat_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/item.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/loadout.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_card.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';

void main() {
  const pistol = Weapon(WeaponType.pistol);
  const dart = Weapon(WeaponType.dart);
  const staff = Weapon(WeaponType.lightningStaff);
  const sword = Weapon(WeaponType.woodenSword);

  Loadout withWeapons(List<Weapon> weapons) => Loadout(weapons: weapons);
  CombatStats withItems(List<Item> items) =>
      Loadout(weapons: const [pistol], items: items).stats;

  group('weapons', () {
    test('tiers scale damage and price', () {
      final tiers = [for (final t in Tier.values) Weapon(pistol.type, t)];
      expect([for (final w in tiers) w.baseDamage], [12, 18, 24, 30]);
      expect([for (final w in tiers) w.price], [27, 49, 70, 92]);
      expect([for (final w in tiers) w.sellPrice], [13, 24, 35, 46]);
    });

    test('merging goes up to tier four and no further', () {
      var loadout = withWeapons(const [pistol, dart, pistol]);
      loadout = loadout.mergeAt(2)!;
      expect(loadout.weapons, const [
        dart,
        Weapon(WeaponType.pistol, Tier.two),
      ]);
      expect(loadout.mergeAt(0), isNull);
      const top = Weapon(WeaponType.pistol, Tier.four);
      const third = Weapon(WeaponType.pistol, Tier.three);
      expect(withWeapons(const [third, third]).mergeAt(0)!.weapons, [top]);
      expect(withWeapons(const [top, top]).mergeAt(0), isNull);
    });

    test('same type of a different tier does not merge', () {
      final loadout = withWeapons(const [
        pistol,
        Weapon(WeaponType.pistol, Tier.two),
      ]);
      expect(loadout.mergeAt(0), isNull);
    });

    test('with six slots taken, only an identical weapon fits', () {
      final full = withWeapons(const [pistol, dart, dart, dart, staff, sword]);
      expect(full.isFull, isTrue);
      expect(full.addWeapon(const Weapon(WeaponType.crossbow)), isNull);
      expect(full.addWeapon(const Weapon(WeaponType.pistol, Tier.two)), isNull);
      final merged = full.addWeapon(pistol)!;
      expect(merged.weapons, hasLength(6));
      expect(merged.weapons.first, const Weapon(WeaponType.pistol, Tier.two));

      const top = Weapon(WeaponType.pistol, Tier.four);
      expect(withWeapons(List.filled(6, top)).addWeapon(top), isNull);
    });

    test('the last weapon cannot be removed', () {
      expect(withWeapons(const [pistol]).removeWeaponAt(0), isNull);
      expect(withWeapons(const [pistol, dart]).removeWeaponAt(0)!.weapons, [
        dart,
      ]);
    });
  });

  group('set bonuses', () {
    test('step up at two, four and six weapons', () {
      double bonus(Weapon weapon, int count) =>
          withWeapons(List.filled(count, weapon)).setBonus(weapon.spec.group);
      expect(
        [for (var n = 1; n <= 6; n++) bonus(pistol, n)],
        [0, 5, 5, 10, 10, 15],
      );
      expect(
        [
          for (final n in [2, 4, 6]) bonus(dart, n),
        ],
        [3, 6, 10],
      );
      expect(
        [
          for (final n in [2, 4, 6]) bonus(staff, n),
        ],
        [8, 16, 25],
      );
      expect(
        [
          for (final n in [2, 4, 6]) bonus(sword, n),
        ],
        [1, 2, 4],
      );
    });

    test('magic bonus raises magic damage only', () {
      final stats = withWeapons(const [staff, staff, pistol]).stats;
      expect(stats.weaponDamage(staff), closeTo(10.8, 1e-9));
      expect(stats.weaponDamage(pistol), 12);
    });

    test('the others feed the shared stats', () {
      final stats = withWeapons(const [
        pistol,
        pistol,
        dart,
        dart,
        sword,
        sword,
      ]).stats;
      expect(stats[StatType.range], 5);
      expect(stats[StatType.crit], 3);
      expect(stats[StatType.armor], 1);
    });
  });

  group('stats', () {
    test('start from the documented base values', () {
      final stats = withItems(const []);
      expect(stats.maxHp, 100);
      expect(stats.moveSpeed, 140);
      expect(stats.magnetRadius, 70);
      expect(stats.weaponInterval(pistol), 1);
      expect(stats.weaponRange(pistol), 220);
      expect(stats.damageTaken(10), 10);
    });

    test('percentages add up before they multiply', () {
      final stats = Loadout(
        weapons: const [pistol],
        // Nâng cấp vĩnh viễn: Máu +20 (2 cấp), Sát thương +20% (5 cấp).
        permanentBonus: const {StatType.maxHp: 20.0, StatType.damage: 20.0},
        upgrades: const [
          UpgradeCard(StatType.damage, Tier.three),
          UpgradeCard(StatType.damage, Tier.four),
          UpgradeCard(StatType.fireRate, Tier.two),
          UpgradeCard(StatType.maxHp, Tier.one),
        ],
      ).stats;
      expect(stats.weaponDamage(pistol), closeTo(12 * 1.5, 1e-9));
      expect(stats.weaponInterval(pistol), closeTo(1 / 1.08, 1e-9));
      expect(stats.maxHp, 130);
    });

    test('item tiers scale the bonus but not the penalty', () {
      expect(const Item(ItemType.chili, Tier.four).stats, {
        StatType.damage: 25.0,
        StatType.maxHp: -5.0,
      });
      expect(const Item(ItemType.bread, Tier.two).price, 45);
    });

    test('duplicate items stack', () {
      final stats = withItems(const [
        Item(ItemType.conicalHat),
        Item(ItemType.conicalHat),
      ]);
      expect(stats[StatType.armor], 6);
      expect(stats.moveSpeed, closeTo(140 * 0.92, 1e-9));
    });

    test('armor cuts 3% per point, and negative armor adds 3%', () {
      final hats = withItems(List.filled(2, const Item(ItemType.conicalHat)));
      expect(hats.damageTaken(50), 41);
      final coffee = withItems(const [Item(ItemType.milkCoffee)]);
      expect(coffee.damageTaken(100), 109);
      expect(hats.damageTaken(0.1), 1);
    });

    test('capped stats stop at their limit', () {
      final stats = CombatStats(
        totals: {for (final stat in StatType.values) stat: 999},
      );
      expect(stats[StatType.armor], 20);
      expect(stats[StatType.dodge], 40);
      expect(stats[StatType.lifesteal], 15);
      expect(stats[StatType.crit], 60);
      expect(stats.moveSpeed, 210);
      expect(stats.damageTaken(100), 40);
      expect(stats[StatType.damage], 999);
      expect(
        StatType.values.where(stats.isCapped).toSet(),
        Balance.statLimits.keys.toSet(),
      );
    });

    test('piling up penalties never leaves the player dead or frozen', () {
      final stats = withItems([
        ...List.filled(50, const Item(ItemType.chili)),
        ...List.filled(50, const Item(ItemType.conicalHat)),
      ]);
      expect(stats.maxHp, 1);
      expect(stats.moveSpeed, greaterThan(0));
    });

    test('chances match their percentages', () {
      final stats = CombatStats(totals: const {StatType.dodge: 25});
      final random = Random(1);
      var dodged = 0;
      for (var i = 0; i < 10000; i++) {
        if (stats.dodges(random)) dodged++;
        expect(stats.isCritical(random), isFalse);
      }
      expect(dodged, closeTo(2500, 200));
    });
  });
}
