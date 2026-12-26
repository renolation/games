import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_config.dart';
import 'package:sinh_ton_mini/features/dailies/domain/daily_quests.dart';

void main() {
  group('sinh nhiệm vụ', () {
    test('đúng số lượng và không trùng loại', () {
      final quests = DailyQuests.generate(day: 100, random: Random(1));
      expect(quests.quests.length, DailyConfig.dailyQuestCount);
      final types = quests.quests.map((q) => q.type).toSet();
      expect(types.length, DailyConfig.dailyQuestCount);
    });

    test('forDay giữ nguyên trong ngày, sinh mới khi sang ngày', () {
      final today = DailyQuests.generate(day: 100, random: Random(1));
      expect(identical(today.forDay(100, Random(2)), today), isTrue);

      final next = today.forDay(101, Random(2));
      expect(next.day, 101);
    });
  });

  group('tiến độ', () {
    // Dùng hạt giống cố định để chắc chắn có mặt loại cần kiểm.
    DailyQuests withTypes(List<DailyQuestType> types) =>
        DailyQuests(day: 1, quests: [for (final t in types) DailyQuest(t)]);

    test('loại sum cộng dồn và chặn ở mục tiêu', () {
      var quests = withTypes([DailyQuestType.slayer]); // kills, target 150
      quests = quests.advance({QuestMetric.kills: 60});
      expect(quests.quests.first.progress, 60);
      quests = quests.advance({QuestMetric.kills: 200});
      expect(quests.quests.first.progress, DailyQuestType.slayer.target);
      expect(quests.quests.first.completed, isTrue);
    });

    test('loại best lấy giá trị cao nhất, không cộng dồn', () {
      var quests = withTypes([
        DailyQuestType.scorer,
      ]); // score, best, target 1500
      quests = quests.advance({QuestMetric.score: 800});
      quests = quests.advance({QuestMetric.score: 500});
      expect(quests.quests.first.progress, 800);
      quests = quests.advance({QuestMetric.score: 1200});
      expect(quests.quests.first.progress, 1200);
    });

    test('chỉ số không liên quan thì không đổi tiến độ', () {
      var quests = withTypes([DailyQuestType.slayer]);
      quests = quests.advance({QuestMetric.runsWon: 999});
      expect(quests.quests.first.progress, 0);
    });
  });

  group('nhận thưởng', () {
    DailyQuests oneSlayer({int progress = 0, bool claimed = false}) =>
        DailyQuests(
          day: 1,
          quests: [
            DailyQuest(
              DailyQuestType.slayer,
              progress: progress,
              claimed: claimed,
            ),
          ],
        );

    test('chưa xong thì không nhận được', () {
      final (after, reward) = oneSlayer(progress: 10).claim(0);
      expect(reward, 0);
      expect(after.quests.first.claimed, isFalse);
    });

    test('xong thì nhận đúng xu và đánh dấu đã nhận', () {
      final (after, reward) = oneSlayer(progress: 150).claim(0);
      expect(reward, DailyQuestType.slayer.reward);
      expect(after.quests.first.claimed, isTrue);
      expect(after.quests.first.claimable, isFalse);
    });

    test('không nhận được lần hai', () {
      final (after, reward) = oneSlayer(progress: 150, claimed: true).claim(0);
      expect(reward, 0);
      expect(
        identical(after, oneSlayer(progress: 150, claimed: true)),
        isFalse,
      );
    });

    test('claimableCount đếm đúng số chờ nhận', () {
      final quests = DailyQuests(
        day: 1,
        quests: [
          DailyQuest(DailyQuestType.slayer, progress: 150),
          DailyQuest(DailyQuestType.champion, progress: 1, claimed: true),
          DailyQuest(DailyQuestType.grinder, progress: 0),
        ],
      );
      expect(quests.claimableCount, 1);
    });
  });
}
