import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/resource_bag.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/time/elapsed.dart';
import 'campaign_progress.dart';
import 'stage.dart';

/// Mức đầu và phần cộng thêm cho mỗi ải đã qua.
typedef IdleRate = ({double base, double perStage});

/// Thu nhập treo máy theo tiến độ.
class IdleRules {
  const IdleRules({
    required this.goldPerMinute,
    required this.expPerMinute,
    required this.pillPerHour,
    required this.chestPerHour,
    required this.stageWeight,
    required this.capacity,
    required this.startWith,
  });

  final IdleRate goldPerMinute;
  final IdleRate expPerMinute;
  final IdleRate pillPerHour;

  final double chestPerHour;

  /// Mỗi ải ở một độ khó tính bằng bao nhiêu ải Thường.
  final Map<Difficulty, double> stageWeight;

  /// Kho đầy sau chừng này thì ngừng tích.
  final Duration capacity;

  /// Có sẵn trong kho lúc vừa mở.
  final Duration startWith;

  double goldRate(CampaignProgress progress, {double boost = 1}) =>
      _at(goldPerMinute, progress) * boost;

  double expRate(CampaignProgress progress, {double boost = 1}) =>
      _at(expPerMinute, progress) * boost;

  Duration storedTime(
    CampaignProgress progress,
    DateTime now, {
    Duration? capacity,
  }) {
    final since = progress.idleSince;
    return since == null
        ? Duration.zero
        : elapsedSince(since, now: now, cap: capacity ?? this.capacity);
  }

  /// Phần kiếm được sau [time]. Số lẻ bỏ đi, không cộng dồn.
  Reward earned(
    CampaignProgress progress,
    Duration time, {
    double goldBoost = 1,
    double expBoost = 1,
  }) {
    final minutes = time.inSeconds / Duration.secondsPerMinute;
    final chests = (chestPerHour * minutes / Duration.minutesPerHour).floor();
    return Reward(
      items: {if (chests > 0) ItemKind.stageChest: chests},
      resources: ResourceBag({
        GameResource.gold: (goldRate(progress, boost: goldBoost) * minutes)
            .floor(),
        GameResource.exp: (expRate(progress, boost: expBoost) * minutes)
            .floor(),
        GameResource.breakthroughPill:
            (_at(pillPerHour, progress) * minutes / Duration.minutesPerHour)
                .floor(),
      }),
    );
  }

  double _at(IdleRate rate, CampaignProgress progress) {
    var stages = 0.0;
    for (final difficulty in Difficulty.values) {
      stages += progress.clearedIn(difficulty) * stageWeight[difficulty]!;
    }
    return rate.base + rate.perStage * stages;
  }
}
