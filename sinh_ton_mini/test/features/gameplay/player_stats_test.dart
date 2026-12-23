import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/player_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_type.dart';

void main() {
  test('without upgrades the stats are the base values', () {
    final stats = PlayerStats();
    expect(stats.maxHp, 100);
    expect(stats.damage, 10);
    expect(stats.fireInterval, 0.8);
    expect(stats.moveSpeed, 140);
    expect(stats.bulletCount, 1);
    expect(stats.magnetRadius, 60);
  });

  test('each upgrade adds a share of the base value per level', () {
    final stats = PlayerStats(
      upgrades: {for (final type in UpgradeType.values) type: 2},
    );
    expect(stats.maxHp, 140);
    expect(stats.damage, closeTo(15, 1e-9));
    // 1,25 phát mỗi giây * 1,3.
    expect(1 / stats.fireInterval, closeTo(1.625, 1e-9));
    expect(stats.moveSpeed, closeTo(168, 1e-9));
    expect(stats.bulletCount, 3);
    expect(stats.magnetRadius, closeTo(96, 1e-9));
  });

  test('permanent upgrades raise the base that run upgrades build on', () {
    final stats = PlayerStats(
      permanentHpLevel: 5,
      permanentDamageLevel: 5,
      upgrades: const {UpgradeType.damage: 1},
    );
    expect(stats.maxHp, 150);
    expect(stats.damage, closeTo(25, 1e-9));
  });

  test('xp needed grows by four each level', () {
    expect([1, 2, 3, 10].map(Balance.xpToNext), [5, 9, 13, 41]);
  });
}
