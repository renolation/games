import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/upgrade_roller.dart';

void main() {
  Map<UpgradeType, int> fullExcept(Set<UpgradeType> open) => {
    for (final type in UpgradeType.values)
      if (!open.contains(type)) type: Balance.maxUpgradeLevel(type),
  };

  test('offers three different upgrades and eventually all of them', () {
    final seen = <UpgradeType>{};
    for (var seed = 0; seed < 100; seed++) {
      final options = rollUpgrades(Random(seed), const {});
      expect(options, hasLength(3));
      expect(options.toSet(), hasLength(3));
      seen.addAll(options);
    }
    expect(seen, UpgradeType.values.toSet());
  });

  test('never offers a full upgrade; extra bullet is full at two', () {
    for (var seed = 0; seed < 100; seed++) {
      final options = rollUpgrades(Random(seed), const {
        UpgradeType.extraBullet: 2,
        UpgradeType.damage: 5,
        UpgradeType.magnet: 4,
      });
      expect(options, isNot(contains(UpgradeType.extraBullet)));
      expect(options, isNot(contains(UpgradeType.damage)));
    }
  });

  test('offers only what is left, down to nothing', () {
    const left = {UpgradeType.magnet, UpgradeType.maxHp};
    expect(rollUpgrades(Random(1), fullExcept(left)).toSet(), left);
    expect(rollUpgrades(Random(1), fullExcept({})), isEmpty);
  });

  test('a reroll avoids the previous options while others remain', () {
    for (var seed = 0; seed < 100; seed++) {
      final random = Random(seed);
      final first = rollUpgrades(random, const {});
      final second = rollUpgrades(random, const {}, avoid: first);
      expect(second.toSet().intersection(first.toSet()), isEmpty);
    }
  });
}
