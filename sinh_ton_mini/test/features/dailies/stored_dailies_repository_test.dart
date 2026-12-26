import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/dailies/data/repositories/stored_dailies_repository.dart';
import 'package:sinh_ton_mini/features/dailies/domain/ad_chest.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_streak.dart';

void main() {
  StoredDailiesRepository open(KeyValueStore store, int today) =>
      StoredDailiesRepository(store, today: today, random: Random(1));

  test('lưu rồi đọc lại giữ nguyên tiến độ, chuỗi và rương', () {
    final store = MemoryStore();
    final repo = open(store, 100);
    final chestTime = DateTime(2026, 12, 26, 9);
    repo.save(
      repo.current.copyWith(
        quests: repo.current.quests.advance({}),
        streak: const DailyStreak(streak: 3, lastClaimDay: 100),
        chest: AdChest(lastOpened: chestTime),
      ),
    );

    final reread = open(store, 100).current;
    expect(reread.streak.streak, 3);
    expect(reread.streak.lastClaimDay, 100);
    expect(reread.chest.lastOpened, chestTime);
    expect(reread.quests.day, 100);
  });

  test('sang ngày mới thì làm mới nhiệm vụ nhưng giữ chuỗi và rương', () {
    final store = MemoryStore();
    final first = open(store, 100);
    first.save(
      first.current.copyWith(
        streak: const DailyStreak(streak: 2, lastClaimDay: 100),
      ),
    );

    final nextDay = open(store, 101).current;
    expect(nextDay.quests.day, 101);
    expect(nextDay.streak.streak, 2);
    expect(nextDay.streak.lastClaimDay, 100);
  });

  test('dữ liệu hỏng thì bắt đầu lại, không ném lỗi', () {
    final store = MemoryStore({'dailies.state': 'not json'});
    final repo = open(store, 100);
    expect(repo.current.quests.day, 100);
    expect(repo.current.streak.streak, 0);
  });
}
