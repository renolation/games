import 'dart:math';

import '../../../gameplay/domain/balance.dart';
import '../daily_quest.dart';
import '../run_report.dart';

/// Kết quả sang ngày: trạng thái mới và số xu tự cộng cho những phần thưởng
/// chưa kịp nhận của ngày cũ.
class Rollover {
  const Rollover(this.state, this.autoCoins);

  final DailiesState state;
  final int autoCoins;
}

/// Toàn bộ trạng thái nhiệm vụ hằng ngày của người chơi: ba việc của ngày và
/// rương ngày. Thuần Dart, bất biến.
class DailiesState {
  const DailiesState({
    required this.day,
    required this.quests,
    this.chestClaimed = false,
  });

  /// Ngày của bộ việc này, theo [epochDay].
  final int day;

  /// Ba việc: Dễ, Vừa, Khó theo đúng thứ tự [QuestGroup.values].
  final List<DailyQuest> quests;

  /// Đã mở rương ngày hôm nay chưa.
  final bool chestClaimed;

  /// Rút một việc cho mỗi nhóm; nếu [previous] có việc cùng nhóm thì tránh lặp.
  static DailiesState generate({
    required int day,
    required Random random,
    DailiesState? previous,
  }) {
    final quests = <DailyQuest>[
      for (final group in QuestGroup.values)
        DailyQuest(_pick(group, random, previous?._typeOf(group))),
    ];
    return DailiesState(day: day, quests: quests);
  }

  static DailyQuestType _pick(
    QuestGroup group,
    Random random,
    DailyQuestType? avoid,
  ) {
    final pool = DailyQuestType.inGroup(group);
    final choices = pool.length > 1 && avoid != null
        ? (pool.where((type) => type != avoid).toList(growable: false))
        : pool;
    return choices[random.nextInt(choices.length)];
  }

  static DailiesState initial(int day, Random random) =>
      generate(day: day, random: random);

  DailyQuestType? _typeOf(QuestGroup group) {
    for (final quest in quests) {
      if (quest.type.group == group) return quest.type;
    }
    return null;
  }

  /// Việc đã xong chưa nhận (để chấm thưởng và chấm đỏ trên Trang chủ).
  int get claimableCount => quests.where((quest) => quest.claimable).length;

  bool get allComplete => quests.every((quest) => quest.completed);

  /// Rương ngày mở được: đã xong cả ba việc và chưa mở.
  bool get chestAvailable => allComplete && !chestClaimed;

  /// Tổng số phần thưởng đang chờ nhận, gồm rương (để hiện chấm trên Trang chủ).
  int get pendingRewards => claimableCount + (chestAvailable ? 1 : 0);

  /// Sang ngày [today]. Cùng ngày hoặc giờ máy bị chỉnh lùi: giữ nguyên, không
  /// việc mới. Sang ngày mới: tự cộng thưởng chưa nhận rồi rút bộ việc mới.
  Rollover rolledTo(int today, Random random) {
    if (today <= day) return Rollover(this, 0);
    final auto =
        quests
            .where((quest) => quest.claimable)
            .fold(0, (sum, quest) => sum + quest.type.reward) +
        (chestAvailable ? Balance.dailyChestReward : 0);
    return Rollover(generate(day: today, random: random, previous: this), auto);
  }

  /// Cộng kết quả một ván vào từng việc.
  DailiesState recordRun(RunReport report) => DailiesState(
    day: day,
    quests: [for (final quest in quests) _advance(quest, report)],
    chestClaimed: chestClaimed,
  );

  static DailyQuest _advance(DailyQuest quest, RunReport report) {
    if (quest.completed) return quest;
    final value = _metric(report, quest.type.metric);
    if (value <= 0) return quest;
    final combined = switch (quest.type.aggregate) {
      QuestAggregate.sum => quest.progress + value,
      QuestAggregate.best => max(quest.progress, value),
    };
    return quest.copyWith(progress: min(combined, quest.type.target));
  }

  static int _metric(RunReport report, QuestMetric metric) => switch (metric) {
    QuestMetric.kills => report.kills,
    QuestMetric.gems => report.gems,
    QuestMetric.levelsCleared => report.levelsCleared,
    QuestMetric.itemsBought => report.itemsBought,
    QuestMetric.weaponsMerged => report.weaponsMerged,
    QuestMetric.bossKills => report.bossKills,
    QuestMetric.oneGroupKills => report.oneGroupKills,
    QuestMetric.noReviveStreak => report.noReviveStreak,
    QuestMetric.inRunLevel => report.inRunLevel,
  };

  /// Nhận thưởng việc ở [index]. Trả về trạng thái mới và số xu (0 nếu chưa
  /// xong hoặc đã nhận).
  (DailiesState, int) claim(int index) {
    final quest = quests[index];
    if (!quest.claimable) return (this, 0);
    final updated = [...quests];
    updated[index] = quest.copyWith(claimed: true);
    return (
      DailiesState(day: day, quests: updated, chestClaimed: chestClaimed),
      quest.type.reward,
    );
  }

  /// Mở rương ngày. [withVideo] true thì thưởng gấp đôi. Trả về trạng thái mới
  /// và số xu (0 nếu chưa xong cả ba hoặc đã mở).
  (DailiesState, int) claimChest({required bool withVideo}) {
    if (!chestAvailable) return (this, 0);
    final reward = withVideo
        ? Balance.dailyChestVideoReward
        : Balance.dailyChestReward;
    return (DailiesState(day: day, quests: quests, chestClaimed: true), reward);
  }

  DailiesState copyWith({
    int? day,
    List<DailyQuest>? quests,
    bool? chestClaimed,
  }) => DailiesState(
    day: day ?? this.day,
    quests: quests ?? this.quests,
    chestClaimed: chestClaimed ?? this.chestClaimed,
  );
}
