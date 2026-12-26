import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/permanent_upgrade.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';

void main() {
  test('năm loại thường giá 50*k, Giáp giá 80*k, đầy cấp thì hết giá', () {
    expect(permanentUpgradeCost(PermanentUpgradeType.hp, 0), 50);
    expect(permanentUpgradeCost(PermanentUpgradeType.damage, 2), 150);
    expect(permanentUpgradeCost(PermanentUpgradeType.speed, 4), 250);
    expect(permanentUpgradeCost(PermanentUpgradeType.armor, 0), 80);
    expect(permanentUpgradeCost(PermanentUpgradeType.armor, 4), 400);
    expect(permanentUpgradeCost(PermanentUpgradeType.hp, 5), isNull);
  });

  test('mua trừ đúng xu và chỉ nâng một loại', () {
    const progress = PlayerProgress(
      coins: 300,
      upgradeLevels: {
        PermanentUpgradeType.hp: 2,
        PermanentUpgradeType.damage: 1,
      },
    );
    // Cấp 2 lên 3 của Máu giá 50*3 = 150.
    final after = progress.buy(PermanentUpgradeType.hp);
    expect(after.coins, 150);
    expect(after.levelOf(PermanentUpgradeType.hp), 3);
    expect(after.levelOf(PermanentUpgradeType.damage), 1);
  });

  test('không mua được khi thiếu xu hoặc đã đầy cấp', () {
    const poor = PlayerProgress(coins: 49);
    expect(poor.canBuy(PermanentUpgradeType.damage), isFalse);
    expect(poor.buy(PermanentUpgradeType.damage), poor);
    const full = PlayerProgress(
      coins: 9999,
      upgradeLevels: {PermanentUpgradeType.hp: 5},
    );
    expect(full.canBuy(PermanentUpgradeType.hp), isFalse);
    expect(full.buy(PermanentUpgradeType.hp), full);
  });

  test('bonus đầu ván cộng đúng theo cấp đã mua', () {
    const progress = PlayerProgress(
      upgradeLevels: {
        PermanentUpgradeType.hp: 3, // +30 máu
        PermanentUpgradeType.damage: 2, // +8% sát thương
        PermanentUpgradeType.speed: 1, // +2% tốc độ chạy
        PermanentUpgradeType.magnet: 2, // +16% tầm hút
        PermanentUpgradeType.startingGems: 4, // +20 ngọc
        PermanentUpgradeType.armor: 5, // +5 giáp
      },
    );
    expect(progress.permanentStatBonus, {
      StatType.maxHp: 30.0,
      StatType.damage: 8.0,
      StatType.moveSpeed: 2.0,
      StatType.magnet: 16.0,
      StatType.armor: 5.0,
    });
    expect(progress.permanentStartingGems, 20);
  });

  test('một ván kết thúc giữ kỷ lục và cộng xu', () {
    const progress = PlayerProgress(bestScore: 500, coins: 10);
    final worse = progress.withFinishedRun(
      score: 100,
      coins: 2,
      completed: true,
    );
    expect(
      worse,
      const PlayerProgress(
        bestScore: 500,
        coins: 12,
        completedRuns: 1,
        totalXp: 100,
      ),
    );
  });
}
