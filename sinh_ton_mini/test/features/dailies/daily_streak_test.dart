import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_config.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_streak.dart';

void main() {
  const rewards = DailyConfig.loginStreakRewards;

  test('lần đầu điểm danh: chuỗi 1, thưởng ngày 1', () {
    final (after, reward) = const DailyStreak().claim(100, rewards: rewards);
    expect(after.streak, 1);
    expect(after.lastClaimDay, 100);
    expect(reward, rewards[0]);
  });

  test('điểm danh liền ngày: chuỗi +1, thưởng tăng', () {
    final day1 = const DailyStreak(streak: 1, lastClaimDay: 100);
    final (after, reward) = day1.claim(101, rewards: rewards);
    expect(after.streak, 2);
    expect(reward, rewards[1]);
  });

  test('bỏ lỡ một ngày: chuỗi về 1', () {
    final stale = const DailyStreak(streak: 5, lastClaimDay: 100);
    final (after, reward) = stale.claim(103, rewards: rewards);
    expect(after.streak, 1);
    expect(reward, rewards[0]);
  });

  test('không điểm danh hai lần trong cùng ngày', () {
    final today = const DailyStreak(streak: 3, lastClaimDay: 100);
    expect(today.canClaim(100), isFalse);
    final (after, reward) = today.claim(100, rewards: rewards);
    expect(reward, 0);
    expect(after, today);
  });

  test('qua ngày 7 thì giữ mức thưởng cuối', () {
    final day7 = DailyStreak(streak: 7, lastClaimDay: 100);
    final (after, reward) = day7.claim(101, rewards: rewards);
    expect(after.streak, 8);
    expect(reward, rewards.last);
  });

  test('pendingStreak cho biết trước chuỗi sắp tới', () {
    expect(
      const DailyStreak(streak: 2, lastClaimDay: 100).pendingStreak(101),
      3,
    );
    expect(
      const DailyStreak(streak: 2, lastClaimDay: 100).pendingStreak(105),
      1,
    );
    expect(
      const DailyStreak(streak: 2, lastClaimDay: 100).pendingStreak(100),
      2,
    );
  });
}
