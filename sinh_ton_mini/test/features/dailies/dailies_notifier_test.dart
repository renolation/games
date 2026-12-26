import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/dailies_di.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_config.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_quests.dart';
import 'package:sinh_ton_mini/features/dailies/domain/day_stamp.dart';
import 'package:sinh_ton_mini/features/dailies/presentation/providers/dailies_notifier.dart';
import 'package:sinh_ton_mini/features/progression/presentation/providers/progress_notifier.dart';

import '../../support/fakes.dart';

void main() {
  final day = DateTime(2026, 12, 26, 12);
  final today = epochDay(day);

  ProviderContainer makeContainer() =>
      ProviderContainer.test(overrides: testOverrides(now: () => day));

  group('điểm danh', () {
    test('lần đầu nhận xu ngày 1 và tăng chuỗi', () {
      final container = makeContainer();
      final notifier = container.read(dailiesProvider.notifier);

      expect(notifier.canCheckIn, isTrue);
      final reward = notifier.checkIn();

      expect(reward, DailyConfig.loginStreakRewards[0]);
      expect(container.read(progressProvider).coins, reward);
      expect(container.read(dailiesProvider).streak.streak, 1);
      expect(notifier.canCheckIn, isFalse);
    });

    test('điểm danh lần hai trong ngày không nhận thêm', () {
      final container = makeContainer();
      final notifier = container.read(dailiesProvider.notifier);
      notifier.checkIn();
      final again = notifier.checkIn();
      expect(again, 0);
      expect(
        container.read(progressProvider).coins,
        DailyConfig.loginStreakRewards[0],
      );
    });
  });

  group('rương quảng cáo', () {
    test('mở rương lần đầu nhận xu rồi vào thời gian hồi', () {
      final container = makeContainer();
      final notifier = container.read(dailiesProvider.notifier);

      expect(notifier.isChestReady, isTrue);
      final reward = notifier.openChest();
      expect(reward, DailyConfig.adChestReward);
      expect(container.read(progressProvider).coins, DailyConfig.adChestReward);

      expect(notifier.isChestReady, isFalse);
      expect(notifier.openChest(), 0);
    });
  });

  group('nhận thưởng nhiệm vụ', () {
    test('nhiệm vụ đã xong cộng đúng xu, nhận một lần', () {
      final container = makeContainer();
      final notifier = container.read(dailiesProvider.notifier);
      final repo = container.read(dailiesRepositoryProvider);

      // Dựng một nhiệm vụ đã hoàn thành (champion: thắng 1 ván).
      repo.save(
        repo.current.copyWith(
          quests: DailyQuests(
            day: today,
            quests: [DailyQuest(DailyQuestType.champion, progress: 1)],
          ),
        ),
      );

      final reward = notifier.claimQuest(0);
      expect(reward, DailyQuestType.champion.reward);
      expect(container.read(progressProvider).coins, reward);
      expect(notifier.claimQuest(0), 0);
    });
  });
}
