import 'dart:math';

import '../ad_chest.dart';
import '../daily_quests.dart';
import '../daily_streak.dart';

/// Toàn bộ trạng thái các tính năng hằng ngày, giữ lại giữa các lần mở app.
class DailiesState {
  const DailiesState({
    required this.quests,
    required this.streak,
    required this.chest,
  });

  final DailyQuests quests;
  final DailyStreak streak;
  final AdChest chest;

  /// Trạng thái ban đầu với bộ nhiệm vụ mới cho [day].
  static DailiesState initial(int day, Random random) => DailiesState(
    quests: DailyQuests.generate(day: day, random: random),
    streak: const DailyStreak(),
    chest: const AdChest(),
  );

  DailiesState copyWith({
    DailyQuests? quests,
    DailyStreak? streak,
    AdChest? chest,
  }) => DailiesState(
    quests: quests ?? this.quests,
    streak: streak ?? this.streak,
    chest: chest ?? this.chest,
  );

  /// Áp kết quả một ván vào nhiệm vụ, tự làm mới bộ nhiệm vụ nếu đã sang ngày.
  DailiesState recordRun(
    Map<QuestMetric, int> metrics, {
    required int today,
    required Random random,
  }) => copyWith(quests: quests.forDay(today, random).advance(metrics));

  /// Làm mới nhiệm vụ khi sang ngày, không đổi gì nếu vẫn trong ngày.
  DailiesState rolledTo(int today, Random random) =>
      copyWith(quests: quests.forDay(today, random));
}
