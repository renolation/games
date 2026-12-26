import '../../gameplay/domain/balance.dart';

/// Ba nhóm việc mỗi ngày: một Dễ, một Vừa, một Khó. Thưởng xu theo nhóm.
enum QuestGroup {
  easy(Balance.questRewardEasy),
  medium(Balance.questRewardMedium),
  hard(Balance.questRewardHard);

  const QuestGroup(this.reward);

  /// Xu nhận khi làm xong một việc của nhóm.
  final int reward;
}

/// Cách gộp giá trị các ván vào tiến độ.
enum QuestAggregate {
  /// Cộng dồn qua các ván trong ngày (vd: tổng số quái hạ).
  sum,

  /// Lấy giá trị cao nhất của một ván (vd: cấp cao nhất trong một ván).
  best,
}

/// Chỉ số của một ván mà nhiệm vụ đếm theo.
enum QuestMetric {
  kills,
  gems,
  levelsCleared,
  itemsBought,
  weaponsMerged,
  bossKills,
  oneGroupKills,
  noReviveStreak,
  inRunLevel,
}

/// Các loại việc, ba loại mỗi nhóm. Mỗi ngày rút một loại cho mỗi nhóm.
enum DailyQuestType {
  // Dễ
  slayer(QuestGroup.easy, QuestMetric.kills, QuestAggregate.sum),
  gemHunter(QuestGroup.easy, QuestMetric.gems, QuestAggregate.sum),
  wanderer(QuestGroup.easy, QuestMetric.levelsCleared, QuestAggregate.sum),
  // Vừa
  shopper(QuestGroup.medium, QuestMetric.itemsBought, QuestAggregate.sum),
  smith(QuestGroup.medium, QuestMetric.weaponsMerged, QuestAggregate.sum),
  specialist(QuestGroup.medium, QuestMetric.oneGroupKills, QuestAggregate.best),
  // Khó
  bossHunter(QuestGroup.hard, QuestMetric.bossKills, QuestAggregate.sum),
  survivor(QuestGroup.hard, QuestMetric.noReviveStreak, QuestAggregate.best),
  veteran(QuestGroup.hard, QuestMetric.inRunLevel, QuestAggregate.best);

  const DailyQuestType(this.group, this.metric, this.aggregate);

  final QuestGroup group;
  final QuestMetric metric;
  final QuestAggregate aggregate;

  int get reward => group.reward;

  /// Giá trị cần đạt để xong việc. Lấy từ [Balance] để gom số liệu một chỗ.
  int get target => switch (metric) {
    QuestMetric.kills => Balance.questKillsTarget,
    QuestMetric.gems => Balance.questGemsTarget,
    QuestMetric.levelsCleared => Balance.questLevelsTarget,
    QuestMetric.itemsBought => Balance.questBuyTarget,
    QuestMetric.weaponsMerged => Balance.questMergeTarget,
    QuestMetric.oneGroupKills => Balance.questGroupKillsTarget,
    QuestMetric.bossKills => Balance.questBossTarget,
    QuestMetric.noReviveStreak => Balance.questNoReviveTarget,
    QuestMetric.inRunLevel => Balance.questInRunLevelTarget,
  };

  /// Các loại thuộc [group].
  static List<DailyQuestType> inGroup(QuestGroup group) =>
      values.where((type) => type.group == group).toList(growable: false);
}

/// Một việc cụ thể trong ngày.
class DailyQuest {
  const DailyQuest(this.type, {this.progress = 0, this.claimed = false});

  final DailyQuestType type;

  /// Tiến độ hiện tại, không vượt [DailyQuestType.target].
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
