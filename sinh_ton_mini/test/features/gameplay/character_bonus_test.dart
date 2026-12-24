import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/constants/app_strings.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/combat_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/loadout.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/regeneration.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/stat_format.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

void main() {
  const staff = Weapon(WeaponType.lightningStaff);
  const sword = Weapon(WeaponType.woodenSword);
  const pistol = Weapon(WeaponType.pistol);

  Loadout loadout(Skin skin, [List<Weapon> weapons = const [pistol]]) =>
      Loadout(character: Balance.characters[skin]!, weapons: weapons);

  test('every character starts with its own stats', () {
    expect(loadout(Skin.chicken).stats.maxHp, 110);
    expect(loadout(Skin.ninjaCat).stats.maxHp, 85);
    expect(
      loadout(Skin.ninjaCat).stats.moveSpeed,
      closeTo(Balance.playerSpeed * 1.15, 0.001),
    );
    expect(loadout(Skin.robot).stats[StatType.armor], 4);
    expect(loadout(Skin.fireFox).stats.damageTaken(100), 109);
    expect(loadout(Skin.thunderBunny).stats[StatType.crit], 12);
  });

  test('the witch strengthens magic, also with a set bonus', () {
    final stats = loadout(Skin.witch).stats;
    expect(stats.weaponDamage(staff), closeTo(12.5, 0.001));
    expect(stats.weaponDamage(pistol), closeTo(10.2, 0.001));
    // Đủ 2 món Phép thưởng thêm 8%.
    final two = loadout(Skin.witch, [staff, staff]).stats;
    expect(two.weaponDamage(staff), closeTo(13.3, 0.001));
  });

  test('the knight strengthens melee only', () {
    final stats = loadout(Skin.knight).stats;
    expect(stats.weaponDamage(sword), closeTo(26, 0.001));
    expect(stats.weaponDamage(pistol), 12);
    expect(stats.weaponRange(sword), closeTo(72, 0.001));
  });

  test('the character stays when the loadout changes', () {
    final changed = loadout(Skin.chicken).addWeapon(sword)!;
    expect(changed.stats.maxHp, 110);
  });

  test('the frog heals 1 hp every 3 seconds on top of regeneration', () {
    final regeneration = Regeneration();
    final stats = CombatStats(totals: const {StatType.regen: 2});
    var healed = 0;
    // 15 giây: 5 lần của nhân vật, 3 lần của chỉ số Hồi máu.
    for (var i = 0; i < 60; i++) {
      healed += regeneration.update(0.25, stats, healEverySeconds: 3);
    }
    expect(healed, 5 + 3 * 2);
  });

  test('the described strengths and weaknesses match the numbers', () {
    for (final skin in Skin.values) {
      final text =
          '${AppStrings.skinStrength(skin.id)} '
          '${AppStrings.skinWeakness(skin.id)}';
      final bonus = Balance.characters[skin]!;
      bonus.stats.forEach((stat, amount) {
        final name = AppStrings.statName(stat.name).toLowerCase();
        expect(text, contains('${formatStatChange(stat, amount)} $name'));
      });
      for (final amount in bonus.groupDamage.values) {
        expect(text, contains(formatStatChange(StatType.damage, amount)));
      }
      if (bonus.enemySlowPercent > 0) {
        expect(text, contains('${formatNumber(bonus.enemySlowPercent)}%'));
      }
    }
  });
}
