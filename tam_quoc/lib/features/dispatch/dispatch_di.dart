import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/bounty.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/entities/reward.dart';
import '../battle/domain/entities/hero_profile.dart';
import '../camp/camp_di.dart';
import '../camp/domain/entities/camp.dart';
import '../campaign/campaign_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/dispatch_codecs.dart' as codecs;
import 'domain/entities/dispatch_rules.dart';
import 'domain/entities/dispatch_trip.dart';
import 'domain/services/dispatch_crew.dart';

const dispatchSlice = codecs.dispatchSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final dispatchRulesProvider = Provider<DispatchRules>(
  (ref) => throw StateError('dispatchRulesProvider must be overridden'),
);

/// Các nhóm đang đi và đã xong; tự cập nhật khi một nhóm về tới.
final tripsProvider = Provider<List<DispatchTrip>>((ref) {
  final now = ref.watch(clockProvider)();
  final trips = [
    for (final trip in ref.watch(
      gameSaveProvider.select((save) => save.read(dispatchSlice)),
    ))
      trip.at(now),
  ];
  final waits = [
    for (final trip in trips)
      if (!trip.isDone(now)) trip.left(now),
  ]..sort();
  if (waits.firstOrNull case final wait?) {
    final timer = Timer(wait, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return trips;
});

/// Việc hôm nay chưa ai nhận.
final openJobsProvider = Provider<List<DispatchJob>>((ref) {
  final daily = ref.watch(dailyProvider);
  return [
    for (final job
        in ref.watch(dispatchRulesProvider).on(ref.watch(todayProvider)))
      if (!daily.has(_jobKey(job))) job,
  ];
});

String _jobKey(DispatchJob job) => 'dispatch.${job.slot}';

final groupLimitProvider = Provider<int>(
  (ref) => ref
      .watch(dispatchRulesProvider)
      .groupsAt(ref.watch(campProvider).levelOf(Building.hall)),
);

/// Tướng đang rảnh, người yếu đứng trước để dành người mạnh cho việc khó.
final freeHeroesProvider = Provider<List<HeroProfile>>((ref) {
  final busy = {for (final trip in ref.watch(tripsProvider)) ...trip.heroIds};
  return [
    for (final hero in ref.watch(rosterHeroesProvider).reversed)
      if (!busy.contains(hero.id)) hero.profile,
  ];
});

/// Có nhóm về tới, hoặc còn chỗ và có việc làm được ngay.
final hasDispatchNewsProvider = Provider<bool>((ref) {
  if (!ref.watch(featureOpenProvider(GameFeature.dispatch))) return false;
  final trips = ref.watch(tripsProvider);
  final now = ref.watch(clockProvider)();
  if (trips.any((trip) => trip.isDone(now))) return true;
  if (trips.length >= ref.watch(groupLimitProvider)) return false;
  final free = ref.watch(freeHeroesProvider);
  return ref
      .watch(openJobsProvider)
      .any((job) => DispatchCrew.pick(job, free) != null);
});

final dispatchControllerProvider = Provider<DispatchController>(
  DispatchController.new,
);

class DispatchController {
  DispatchController(this._ref);

  final Ref _ref;

  /// Quà của [job] nếu đi lúc này.
  Reward rewardOf(DispatchJob job, {bool isUnited = false}) {
    final rewardFor = _ref.read(bountyRewardProvider);
    final percent = _ref.read(dispatchRulesProvider).sameFactionPercent;
    var bag = job.pay.fixed.resources;
    for (final MapEntry(key: kind, value: minutes)
        in job.pay.idleMinutes.entries) {
      final amount = rewardFor(Bounty(idleMinutes: minutes)).resources[kind];
      bag += ResourceBag({kind: amount < 1 ? 1 : amount});
    }
    if (!isUnited) return Reward(resources: bag);
    return Reward(
      resources: ResourceBag({
        for (final MapEntry(:key, :value) in bag.entries)
          // Lệnh chiêu mộ không nhân, món nhỏ vẫn thêm được ít nhất 1.
          key: key == GameResource.recruitOrder
              ? value
              : (value * (100 + percent) / 100).ceil(),
      }),
    );
  }

  /// Cử [heroIds] đi; false khi hết nhóm, việc đã nhận hoặc người không hợp.
  bool send(DispatchJob job, List<String> heroIds) {
    final free = {
      for (final hero in _ref.read(freeHeroesProvider)) hero.id: hero,
    };
    final crew = [for (final id in heroIds) ?free[id]];
    final trips = _ref.read(tripsProvider);
    if (crew.length != heroIds.length ||
        !DispatchCrew.fits(job, crew) ||
        trips.length >= _ref.read(groupLimitProvider) ||
        !_ref.read(openJobsProvider).any((it) => it.id == job.id)) {
      return false;
    }
    final trip = DispatchTrip(
      jobId: job.id,
      heroIds: heroIds,
      start: _ref.read(clockProvider)(),
      time: job.time,
      reward: rewardOf(job, isUnited: DispatchCrew.isUnited(crew)),
    );
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.write(dispatchSlice, [...trips, trip]);
      _ref.read(dailyMarkerProvider)(draft, _jobKey(job));
      _ref.read(activityTrackerProvider)(draft, Activity.dispatch);
    });
    return true;
  }

  /// Nhận quà của [only], hoặc của mọi nhóm đã về.
  Reward claim([DispatchTrip? only]) {
    final now = _ref.read(clockProvider)();
    final trips = _ref.read(tripsProvider);
    final done = [
      for (final trip in trips)
        if (trip.isDone(now) &&
            (only == null ||
                (trip.jobId == only.jobId && trip.start == only.start)))
          trip,
    ];
    if (done.isEmpty) return Reward.none;
    final reward = done.fold(Reward.none, (sum, trip) => sum + trip.reward);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.write(dispatchSlice, [
        for (final trip in trips)
          if (!done.contains(trip)) trip,
      ]);
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return reward;
  }

  /// Sửa mốc giờ nếu giờ máy từng bị chỉnh, và xem lại ai đã về.
  void settle() {
    final now = _ref.read(clockProvider)();
    final trips = _ref.read(gameSaveProvider).read(dispatchSlice);
    if (trips.any((trip) => now.isBefore(trip.start))) {
      _ref
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.write(dispatchSlice, [
              for (final trip in trips) trip.at(now),
            ]),
          );
    }
    _ref.invalidate(tripsProvider);
  }
}
