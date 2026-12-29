import '../../../../core/entities/reward.dart';
import '../../../../core/time/elapsed.dart';

/// Một nhóm đang đi làm, hoặc đã xong và chờ nhận quà.
class DispatchTrip {
  const DispatchTrip({
    required this.jobId,
    required this.heroIds,
    required this.start,
    required this.time,
    required this.reward,
  });

  final String jobId;
  final List<String> heroIds;
  final DateTime start;
  final Duration time;

  /// Chốt lúc cử đi, nên đổi số liệu hay qua ải giữa chừng không làm mất quà.
  final Reward reward;

  Duration left(DateTime now) =>
      time - elapsedSince(start, now: now, cap: time);

  bool isDone(DateTime now) => left(now) == Duration.zero;

  /// Giờ máy bị chỉnh lùi thì coi như mới đi, không phải đợi lâu hơn.
  DispatchTrip at(DateTime now) => now.isBefore(start)
      ? DispatchTrip(
          jobId: jobId,
          heroIds: heroIds,
          start: now,
          time: time,
          reward: reward,
        )
      : this;
}
