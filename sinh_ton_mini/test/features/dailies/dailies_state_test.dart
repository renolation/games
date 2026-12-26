import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_quest.dart';
import 'package:sinh_ton_mini/features/dailies/domain/entities/dailies_state.dart';
import 'package:sinh_ton_mini/features/dailies/domain/run_report.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';

void main() {
  DailiesState completed() => const DailiesState(
    day: 10,
    quests: [
      DailyQuest(DailyQuestType.slayer, progress: Balance.questKillsTarget),
      DailyQuest(DailyQuestType.shopper, progress: Balance.questBuyTarget),
      DailyQuest(DailyQuestType.bossHunter, progress: Balance.questBossTarget),
    ],
  );

  group('generate', () {
    test('rút đúng ba việc, mỗi nhóm một việc', () {
      final state = DailiesState.generate(day: 1, random: Random(1));
      expect(state.quests.length, 3);
      expect(state.quests.map((q) => q.type.group).toList(), [
        QuestGroup.easy,
        QuestGroup.medium,
        QuestGroup.hard,
      ]);
    });

    test('tránh lặp loại của ngày hôm trước trong cùng nhóm', () {
      // Thử nhiều hạt giống: nhóm nào có nhiều lựa chọn thì không được lặp lại.
      for (var seed = 0; seed < 30; seed++) {
        final previous = DailiesState.generate(day: 1, random: Random(seed));
        final next = DailiesState.generate(
          day: 2,
          random: Random(seed + 100),
          previous: previous,
        );
        for (var i = 0; i < 3; i++) {
          expect(next.quests[i].type, isNot(previous.quests[i].type));
        }
      }
    });
  });

  group('recordRun', () {
    test('cộng dồn loại sum, lấy cao nhất loại best', () {
      var state = const DailiesState(
        day: 1,
        quests: [
          DailyQuest(DailyQuestType.slayer), // kills, sum
          DailyQuest(DailyQuestType.smith), // merges, sum
          DailyQuest(DailyQuestType.veteran), // inRunLevel, best
        ],
      );
      state = state
          .recordRun(
            const RunReport(kills: 40, weaponsMerged: 1, inRunLevel: 5),
          )
          .recordRun(
            const RunReport(kills: 30, weaponsMerged: 1, inRunLevel: 3),
          );
      expect(state.quests[0].progress, 70); // 40 + 30
      expect(state.quests[1].progress, 2); // 1 + 1
      expect(state.quests[2].progress, 5); // max(5, 3)
    });

    test('không vượt quá mục tiêu', () {
      final state = const DailiesState(
        day: 1,
        quests: [DailyQuest(DailyQuestType.bossHunter)],
      ).recordRun(const RunReport(bossKills: 3));
      expect(state.quests[0].progress, Balance.questBossTarget);
      expect(state.quests[0].completed, isTrue);
    });

    test('nhặt ngọc cộng dồn ngọc nhặt được qua các ván, chặn ở mục tiêu', () {
      var state = const DailiesState(
        day: 1,
        quests: [DailyQuest(DailyQuestType.gemHunter)], // gems, sum
      );
      state = state
          .recordRun(const RunReport(gems: 30))
          .recordRun(const RunReport(gems: 25));
      expect(state.quests[0].progress, 55); // 30 + 25
      expect(state.quests[0].completed, isFalse);
      state = state.recordRun(const RunReport(gems: 40));
      expect(state.quests[0].progress, Balance.questGemsTarget); // chặn ở 80
      expect(state.quests[0].completed, isTrue);
    });
  });

  group('claim việc', () {
    test('việc xong cộng đúng xu, nhận một lần', () {
      var state = completed();
      final (afterFirst, reward) = state.claim(0);
      expect(reward, QuestGroup.easy.reward);
      state = afterFirst;
      expect(state.quests[0].claimed, isTrue);
      expect(state.claim(0).$2, 0);
    });

    test('việc chưa xong không nhận được', () {
      const state = DailiesState(
        day: 1,
        quests: [DailyQuest(DailyQuestType.slayer, progress: 1)],
      );
      expect(state.claim(0).$2, 0);
    });
  });

  group('rương ngày', () {
    test('chỉ mở được khi xong cả ba', () {
      const notDone = DailiesState(
        day: 1,
        quests: [
          DailyQuest(DailyQuestType.slayer, progress: 1),
          DailyQuest(DailyQuestType.shopper, progress: Balance.questBuyTarget),
          DailyQuest(
            DailyQuestType.bossHunter,
            progress: Balance.questBossTarget,
          ),
        ],
      );
      expect(notDone.chestAvailable, isFalse);
      expect(notDone.claimChest(withVideo: false).$2, 0);
    });

    test('mở thường và mở bằng video cho đúng xu, chỉ một lần', () {
      final (afterChest, reward) = completed().claimChest(withVideo: false);
      expect(reward, Balance.dailyChestReward);
      expect(afterChest.chestAvailable, isFalse);
      expect(afterChest.claimChest(withVideo: true).$2, 0);

      expect(
        completed().claimChest(withVideo: true).$2,
        Balance.dailyChestVideoReward,
      );
    });
  });

  group('sang ngày', () {
    test('cùng ngày hoặc lùi ngày: giữ nguyên, không tự cộng', () {
      final state = completed();
      expect(state.rolledTo(10, Random(1)).autoCoins, 0);
      expect(identical(state.rolledTo(10, Random(1)).state, state), isTrue);
      // Giờ máy lùi lại: không việc mới.
      expect(identical(state.rolledTo(5, Random(1)).state, state), isTrue);
    });

    test('sang ngày mới: tự cộng thưởng chưa nhận và rút bộ mới', () {
      final rollover = completed().rolledTo(11, Random(1));
      final expected =
          QuestGroup.easy.reward +
          QuestGroup.medium.reward +
          QuestGroup.hard.reward +
          Balance.dailyChestReward;
      expect(rollover.autoCoins, expected);
      expect(rollover.state.day, 11);
      expect(rollover.state.chestClaimed, isFalse);
      expect(rollover.state.quests.every((q) => q.progress == 0), isTrue);
    });
  });
}
