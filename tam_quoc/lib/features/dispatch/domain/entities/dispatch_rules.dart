import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/entities/resource_bag.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/random/game_random.dart';
import '../../../../core/time/game_day.dart';

/// Phần quà trước khi quy số phút treo máy ra vàng, kinh nghiệm, đan.
class JobPay {
  const JobPay({required this.idleMinutes, this.fixed = Reward.none});

  final Map<GameResource, int> idleMinutes;
  final Reward fixed;
}

/// Một việc có thể nhận trong ngày.
class DispatchJob {
  const DispatchJob({
    required this.id,
    required this.name,
    required this.slot,
    required this.time,
    required this.heroCount,
    required this.pay,
    this.roles = const [],
    this.faction,
  });

  final String id;
  final String name;

  /// Vị trí trong danh sách của ngày.
  final int slot;
  final Duration time;
  final int heroCount;

  /// Mỗi vai cần ít nhất một tướng.
  final List<HeroRole> roles;

  /// Cần ít nhất một tướng phe này.
  final Faction? faction;
  final JobPay pay;

  DispatchJob withPay(JobPay pay) => DispatchJob(
    id: id,
    name: name,
    slot: slot,
    time: time,
    heroCount: heroCount,
    pay: pay,
    roles: roles,
    faction: faction,
  );
}

class DispatchRules {
  const DispatchRules({
    required this.slots,
    required this.orderSlot,
    required this.orderEveryDays,
    required this.groupsByHall,
    required this.sameFactionPercent,
  });

  /// Mỗi ngày lấy một việc từ mỗi nhóm.
  final List<List<DispatchJob>> slots;

  /// Nhóm việc thỉnh thoảng có thêm một lệnh chiêu mộ.
  final int orderSlot;
  final int orderEveryDays;

  /// Số nhóm đi cùng lúc, từ cấp Đại Sảnh nào.
  final List<({int hall, int count})> groupsByHall;
  final int sameFactionPercent;

  int groupsAt(int hall) =>
      groupsByHall.lastWhere((it) => hall >= it.hall).count;

  /// Cấp Đại Sảnh kế tiếp cho thêm một nhóm; null khi đã đủ.
  int? nextGroupAt(int hall) =>
      groupsByHall.where((it) => it.hall > hall).firstOrNull?.hall;

  Iterable<DispatchJob> get allJobs => slots.expand((jobs) => jobs);

  /// Việc của [day]; ai mở vào ngày đó cũng thấy như nhau.
  List<DispatchJob> on(GameDay day) {
    final random = GameRandom(day.number);
    return [
      for (final (slot, jobs) in slots.indexed)
        _withOrder(jobs[random.nextInt(jobs.length)], slot, day),
    ];
  }

  DispatchJob _withOrder(DispatchJob job, int slot, GameDay day) =>
      slot != orderSlot || day.number % orderEveryDays != 0
      ? job
      : job.withPay(
          JobPay(
            idleMinutes: job.pay.idleMinutes,
            fixed: job.pay.fixed + _oneOrder,
          ),
        );

  static final _oneOrder = Reward(
    resources: ResourceBag({GameResource.recruitOrder: 1}),
  );
}
