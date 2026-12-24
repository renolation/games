import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/constants/app_strings.dart';
import 'package:sinh_ton_mini/core/drawing/game_art.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/item.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/loadout_text.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/stat_format.dart';

void main() {
  test('amounts have a sign, a Vietnamese comma and a unit', () {
    expect(formatStatChange(StatType.damage, 8), '+8%');
    expect(formatStatChange(StatType.crit, 4.5), '+4,5%');
    expect(formatStatChange(StatType.armor, -3), '−3');
    expect(formatStatChange(StatType.maxHp, 10), '+10');
  });

  test('weapons and items describe themselves', () {
    expect(const Weapon(WeaponType.pistol).damageText, '12');
    expect(const Weapon(WeaponType.shotgun).damageText, '6 × 4');
    expect(
      const Weapon(WeaponType.pistol, Tier.two).nameWithTier,
      'Súng lục bậc II',
    );
    const coffee = Item(ItemType.milkCoffee, Tier.two);
    expect(coffee.plusText, '+18% tốc độ bắn');
    expect(coffee.minusText, '−3 giáp');
    expect(const Item(ItemType.bread).minusText, isEmpty);
  });

  test('every weapon, item and stat has a name and a picture', () {
    for (final type in WeaponType.values) {
      expect(AppStrings.weaponName(type.name), isNotEmpty);
      expect(GameArt.of(type), isNotNull);
    }
    for (final type in ItemType.values) {
      expect(AppStrings.itemName(type.name), isNotEmpty);
      expect(GameArt.of(type), isNotNull);
    }
    for (final stat in StatType.values) {
      expect(AppStrings.statName(stat.name), isNotEmpty);
      expect(GameArt.of(stat), isNotNull);
    }
  });
}
