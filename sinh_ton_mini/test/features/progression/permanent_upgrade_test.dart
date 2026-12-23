import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/permanent_upgrade.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';

void main() {
  test('level k costs 50 * k, and a full upgrade has no next cost', () {
    expect(permanentUpgradeCost(0), 50);
    expect(permanentUpgradeCost(2), 150);
    expect(permanentUpgradeCost(4), 250);
    expect(permanentUpgradeCost(5), isNull);
  });

  test('buying spends exact coins and raises only that upgrade', () {
    const progress = PlayerProgress(coins: 150, hpLevel: 2, damageLevel: 1);
    expect(
      progress.buy(PermanentUpgradeType.hp),
      const PlayerProgress(hpLevel: 3, damageLevel: 1),
    );
  });

  test('cannot buy when short of coins or already full', () {
    const poor = PlayerProgress(coins: 49);
    expect(poor.canBuy(PermanentUpgradeType.damage), isFalse);
    expect(poor.buy(PermanentUpgradeType.damage), poor);
    const full = PlayerProgress(coins: 9999, hpLevel: 5);
    expect(full.canBuy(PermanentUpgradeType.hp), isFalse);
    expect(full.buy(PermanentUpgradeType.hp), full);
  });

  test('a finished run keeps the best score and adds coins', () {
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
    final abandoned = progress.withFinishedRun(
      score: 600,
      coins: 12,
      completed: false,
    );
    expect(
      abandoned,
      const PlayerProgress(bestScore: 600, coins: 22, totalXp: 600),
    );
  });
}
