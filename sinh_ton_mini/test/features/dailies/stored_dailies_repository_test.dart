import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/dailies/data/repositories/stored_dailies_repository.dart';
import 'package:sinh_ton_mini/features/dailies/domain/day_stamp.dart';
import 'package:sinh_ton_mini/features/dailies/domain/run_report.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';

void main() {
  final day26 = DateTime(2026, 12, 26, 12);
  final day27 = DateTime(2026, 12, 27, 12);

  // Mọi việc xong sau một ván, bất kể loại nào được rút.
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

  late List<int> granted;
  StoredDailiesRepository open(KeyValueStore store, DateTime when) =>
      StoredDailiesRepository(
        store,
        clock: () => when,
        random: Random(1),
        grantCoins: granted.add,
      );

  setUp(() => granted = []);

  test('mở mới thì rút bộ của hôm nay và ghi lại', () {
    final store = MemoryStore();
    final repo = open(store, day26);
    expect(repo.current.day, epochDay(day26));
    expect(repo.current.quests.length, 3);
    expect(store.readString('dailies.state'), isNotNull);
  });

  test('lưu tiến độ, đọc lại cùng ngày giữ nguyên', () {
    final store = MemoryStore();
    final first = open(store, day26);
    first.recordRun(everything);
    final types = first.current.quests.map((q) => q.type).toList();

    final reread = open(store, day26).current;
    expect(reread.day, epochDay(day26));
    expect(reread.quests.map((q) => q.type).toList(), types);
    expect(reread.quests.every((q) => q.completed), isTrue);
  });

  test('nhận thưởng việc cộng xu một lần', () {
    final store = MemoryStore();
    final repo = open(store, day26);
    repo.recordRun(everything);

    final reward = repo.claimQuest(0);
    expect(reward, greaterThan(0));
    expect(granted, [reward]);
    expect(repo.claimQuest(0), 0);
    expect(granted, [reward]);
  });

  test('mở rương ngày khi xong cả ba', () {
    final store = MemoryStore();
    final repo = open(store, day26);
    repo.recordRun(everything);
    expect(repo.claimChest(withVideo: true), Balance.dailyChestVideoReward);
    expect(granted, [Balance.dailyChestVideoReward]);
    expect(repo.claimChest(withVideo: false), 0);
  });

  test('sang ngày mới tự cộng thưởng chưa nhận rồi rút bộ mới', () {
    final store = MemoryStore();
    open(store, day26).recordRun(everything); // xong cả ba, chưa nhận

    granted = [];
    final nextDay = open(store, day27);
    final expected =
        Balance.questRewardEasy +
        Balance.questRewardMedium +
        Balance.questRewardHard +
        Balance.dailyChestReward;
    expect(granted, [expected]);
    expect(nextDay.current.day, epochDay(day27));
    expect(nextDay.current.quests.every((q) => q.progress == 0), isTrue);
  });

  test('giờ máy lùi lại thì không rút bộ mới, không cộng thưởng', () {
    final store = MemoryStore();
    final today = open(store, day27);
    final types = today.current.quests.map((q) => q.type).toList();

    granted = [];
    final back = open(store, day26); // lùi một ngày
    expect(granted, isEmpty);
    expect(back.current.day, epochDay(day27));
    expect(back.current.quests.map((q) => q.type).toList(), types);
  });

  test('dữ liệu hỏng thì bắt đầu lại, không ném lỗi', () {
    final store = MemoryStore({'dailies.state': 'not json'});
    final repo = open(store, day26);
    expect(repo.current.day, epochDay(day26));
    expect(repo.current.quests.length, 3);
  });
}
