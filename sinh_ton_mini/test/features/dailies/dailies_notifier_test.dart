import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/dailies_di.dart';
import 'package:sinh_ton_mini/features/dailies/domain/run_report.dart';
import 'package:sinh_ton_mini/features/dailies/presentation/providers/dailies_notifier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/progression/presentation/providers/progress_notifier.dart';

import '../../support/fakes.dart';

void main() {
  final day = DateTime(2026, 12, 26, 12);

  const everything = RunReport(
    kills: 1000,
    gems: 1000,
    levelsCleared: 100,
    itemsBought: 100,
    weaponsMerged: 100,
    bossKills: 10,
    oneGroupKills: 1000,
    noReviveStreak: 100,
    inRunLevel: 100,
  );

  ProviderContainer makeContainer() =>
      ProviderContainer.test(overrides: testOverrides(now: () => day));

  test('nhận thưởng việc cộng xu vào tiến trình người chơi', () {
    final container = makeContainer();
    final notifier = container.read(dailiesProvider.notifier);
    container.read(dailiesRepositoryProvider).recordRun(everything);

    final reward = notifier.claimQuest(0);
    expect(reward, greaterThan(0));
    expect(container.read(progressProvider).coins, reward);
    expect(notifier.claimQuest(0), 0);
  });

  test('mở rương ngày cộng xu và cập nhật state', () {
    final container = makeContainer();
    final notifier = container.read(dailiesProvider.notifier);
    container.read(dailiesRepositoryProvider).recordRun(everything);

    final reward = notifier.claimChest(withVideo: false);
    expect(reward, Balance.dailyChestReward);
    expect(container.read(progressProvider).coins, Balance.dailyChestReward);
    expect(container.read(dailiesProvider).chestClaimed, isTrue);
  });

  test('thời gian tới việc mới nằm trong một ngày', () {
    final container = makeContainer();
    final remaining = container
        .read(dailiesProvider.notifier)
        .timeUntilRollover;
    expect(remaining.inHours, 12); // 12:00 trưa tới 0 giờ hôm sau là 12 giờ
    expect(remaining, const Duration(hours: 12));
  });
}
