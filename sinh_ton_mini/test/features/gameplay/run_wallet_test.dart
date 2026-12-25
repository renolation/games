import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_wallet.dart';

void main() {
  test('collected gems are both money and xp', () {
    final wallet = const RunWallet().collect(4);
    expect((wallet.gems, wallet.xp, wallet.level), (4, 4, 1));
    final next = wallet.collect(4);
    expect((next.gems, next.xp, next.level), (8, 0, 2));
    expect(next.pendingUpgrades, 1);
  });

  test('several levels at once queue one pick each, lowest level first', () {
    // 8 + 14 + 20 = 42 XP đưa cấp 1 lên cấp 4.
    var wallet = const RunWallet().collect(43);
    expect((wallet.level, wallet.xp, wallet.pendingUpgrades), (4, 1, 3));
    final levels = <int>[];
    while (wallet.pendingUpgrades > 0) {
      levels.add(wallet.choosingLevel);
      wallet = wallet.useUpgrade();
    }
    expect(levels, [2, 3, 4]);
    expect(wallet.useUpgrade(), wallet);
  });

  test('spending keeps xp and is refused without enough gems', () {
    final wallet = const RunWallet().collect(10);
    final paid = wallet.spend(10)!;
    expect((paid.gems, paid.level, paid.xp), (0, 2, 2));
    expect(paid.spend(1), isNull);
  });

  test('money from videos gives no xp', () {
    final wallet = const RunWallet().addMoney(20);
    expect((wallet.gems, wallet.level, wallet.xp), (20, 1, 0));
  });

  test('fractions of the gem bonus add up instead of being lost', () {
    var wallet = const RunWallet();
    for (var i = 0; i < 20; i++) {
      wallet = wallet.collect(1, bonusPercent: 5);
    }
    expect(wallet.gems, 21);
    expect(wallet.gemRemainder, 0);
  });
}
