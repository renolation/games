import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';

void main() {
  test('there are five maps numbered from one', () {
    expect(Balance.adventureMaps, hasLength(Balance.mapCount));
    for (var i = 0; i < Balance.mapCount; i++) {
      expect(Balance.adventureMaps[i].index, i);
      expect(Balance.adventureMaps[i].number, i + 1);
    }
  });

  test('factors and boss hp match the design', () {
    expect(
      [for (final m in Balance.adventureMaps) m.hpFactor],
      [1.0, 1.1, 1.2, 1.3, 1.4],
    );
    expect(
      [for (final m in Balance.adventureMaps) m.damageFactor],
      [1.0, 1.08, 1.16, 1.24, 1.32],
    );
    expect(
      [for (final m in Balance.adventureMaps) m.bossHp],
      [4500, 5200, 6000, 6800, 7600],
    );
  });

  test('the first map leaves the base numbers unchanged', () {
    final first = Balance.adventureMaps.first;
    expect(first.scaledHp(100), 100);
    expect(first.scaledDamage(50), 50);
    expect(first.bossHp, Balance.boss.hp);
  });

  test('later maps scale hp and damage by their factor', () {
    final map = Balance.adventureMaps[2];
    expect(map.scaledHp(100), closeTo(120, 1e-9));
    expect(map.scaledDamage(50), closeTo(58, 1e-9));
  });
}
