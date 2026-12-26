import 'dart:math';

import 'daily_config.dart';

/// Chỉ số của một ván mà nhiệm vụ đếm theo.
enum QuestMetric {
  /// Số quái hạ được.
  kills,

  /// Số ngọc nhặt trong ván.
  gems,

  /// Số ván đã chơi (mỗi ván tính 1).
  runsPlayed,

  /// Số ván thắng (hạ trùm).
  runsWon,

  /// Đợt/màn cao nhất chạm tới trong một ván.
  waveReached,

  /// Điểm của một ván.
  score,
}

/// Cách gộp giá trị của mỗi ván vào tiến độ nhiệm vụ.
enum QuestAggregate {
  /// Cộng dồn qua các ván trong ngày (vd: tổng số quái hạ).
  sum,

  /// Lấy giá trị cao nhất của một ván (vd: đợt cao nhất, điểm cao nhất).
  best,
}

/// Các loại nhiệm vụ hằng ngày, kèm mục tiêu và phần thưởng xu.
enum DailyQuestType {
  slayer(
    metric: QuestMetric.kills,
    aggregate: QuestAggregate.sum,
    target: 150,
    reward: 40,
  ),
  collector(
    metric: QuestMetric.gems,
    aggregate: QuestAggregate.sum,
    target: 250,
    reward: 40,
  ),
  grinder(
    metric: QuestMetric.runsPlayed,
    aggregate: QuestAggregate.sum,
    target: 3,
    reward: 30,
  ),
  champion(
    metric: QuestMetric.runsWon,
    aggregate: QuestAggregate.sum,
    target: 1,
    reward: 60,
  ),
  explorer(
    metric: QuestMetric.waveReached,
    aggregate: QuestAggregate.best,
    target: 8,
    reward: 50,
  ),
  scorer(
    metric: QuestMetric.score,
    aggregate: QuestAggregate.best,
    target: 1500,
    reward: 50,
  );

  const DailyQuestType({
    required this.metric,
    required this.aggregate,
    required this.target,
    required this.reward,
  });

  final QuestMetric metric;
  final QuestAggregate aggregate;
  final int target;
  final int reward;
}

/// Một nhiệm vụ cụ thể trong ngày.
class DailyQuest {
  const DailyQuest(this.type, {this.progress = 0, this.claimed = false});

  final DailyQuestType type;

  /// Tiến độ hiện tại, không bao giờ vượt [DailyQuestType.target].
  final int progress;

  /// Đã nhận thưởng hay chưa.
  final bool claimed;

  bool get completed => progress >= type.target;

  /// Đã xong nhưng chưa nhận thưởng.
  bool get claimable => completed && !claimed;

  DailyQuest copyWith({int? progress, bool? claimed}) => DailyQuest(
    type,
    progress: progress ?? this.progress,
    claimed: claimed ?? this.claimed,
  );

  Object get _values => (type, progress, claimed);

  @override
  bool operator ==(Object other) =>
      other is DailyQuest && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}

/// Bộ nhiệm vụ của một ngày.
class DailyQuests {
  const DailyQuests({required this.day, required this.quests});

  /// Ngày của bộ nhiệm vụ này, theo [epochDay].
  final int day;

  final List<DailyQuest> quests;

  /// Sinh [DailyConfig.dailyQuestCount] nhiệm vụ khác loại cho [day].
  static DailyQuests generate({required int day, required Random random}) {
    final pool = List<DailyQuestType>.of(DailyQuestType.values)
      ..shuffle(random);
    final chosen = pool.take(DailyConfig.dailyQuestCount);
    return DailyQuests(
      day: day,
      quests: [for (final type in chosen) DailyQuest(type)],
    );
  }

  /// Giữ nguyên nếu vẫn trong ngày [today], ngược lại sinh bộ mới.
  DailyQuests forDay(int today, Random random) =>
      today == day ? this : generate(day: today, random: random);

  /// Cộng kết quả một ván vào mọi nhiệm vụ. [metrics] là giá trị từng chỉ số
  /// của ván vừa xong.
  DailyQuests advance(Map<QuestMetric, int> metrics) => DailyQuests(
    day: day,
    quests: [
      for (final quest in quests)
        _advanceOne(quest, metrics[quest.type.metric] ?? 0),
    ],
  );

  static DailyQuest _advanceOne(DailyQuest quest, int value) {
    if (value <= 0 || quest.completed) return quest;
    final combined = switch (quest.type.aggregate) {
      QuestAggregate.sum => quest.progress + value,
      QuestAggregate.best => value > quest.progress ? value : quest.progress,
    };
    return quest.copyWith(progress: min(combined, quest.type.target));
  }

  /// Nhận thưởng nhiệm vụ ở vị trí [index]. Trả về bộ mới và số xu thưởng; xu
  /// bằng 0 nếu nhiệm vụ chưa xong hoặc đã nhận.
  (DailyQuests, int) claim(int index) {
    final quest = quests[index];
    if (!quest.claimable) return (this, 0);
    final updated = [...quests];
    updated[index] = quest.copyWith(claimed: true);
    return (DailyQuests(day: day, quests: updated), quest.type.reward);
  }

  /// Số nhiệm vụ đang chờ nhận thưởng, để chấm đỏ trên Trang chủ.
  int get claimableCount => quests.where((quest) => quest.claimable).length;
}
