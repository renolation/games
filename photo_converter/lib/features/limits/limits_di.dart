import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import 'data/google_rewarded_ads.dart';
import 'data/play_plan_store.dart';
import 'data/stored_limits.dart';
import 'domain/entities/plan.dart';
import 'domain/limit_config.dart';
import 'domain/repositories/plan_store.dart';
import 'domain/repositories/points_repository.dart';
import 'domain/services/rewarded_ads.dart';

final rewardedAdsProvider = Provider<RewardedAds>((ref) => GoogleRewardedAds());
final planStoreProvider = Provider<PlanStore>((ref) => PlayPlanStore());
final pointsRepositoryProvider = Provider<PointsRepository>(
  (ref) => StoredPointsRepository(ref.watch(preferencesProvider)),
);
final planCacheProvider = Provider<PlanCache>(
  (ref) => StoredPlanCache(ref.watch(preferencesProvider)),
);

final pointsProvider = NotifierProvider<PointsNotifier, int>(
  PointsNotifier.new,
);

class PointsNotifier extends Notifier<int> {
  @override
  int build() {
    final repository = ref.watch(pointsRepositoryProvider);
    final stored = repository.read();
    if (stored != null) return stored;
    unawaited(repository.write(LimitConfig.welcomePoints));
    return LimitConfig.welcomePoints;
  }

  /// For one ad that was watched to its reward.
  Future<void> addAdReward() => _set(state + LimitConfig.pointsPerAd);

  /// For one photo that was converted.
  Future<void> spendOnPhoto() =>
      _set((state - LimitConfig.pointsPerPhoto).clamp(0, state));

  Future<void> _set(int points) {
    state = points;
    return ref.read(pointsRepositoryProvider).write(points);
  }
}

/// The plan the user has, null without one.
final planProvider = NotifierProvider<PlanNotifier, PlanKind?>(
  PlanNotifier.new,
);

class PlanNotifier extends Notifier<PlanKind?> {
  @override
  PlanKind? build() {
    final changes = ref.watch(planStoreProvider).activations.listen(_set);
    ref.onDispose(changes.cancel);
    return ref.watch(planCacheProvider).read();
  }

  /// Compares with the store. Returns false when it cannot be reached, and
  /// then what is stored on the phone stays valid.
  Future<bool> refresh() async {
    final owned = await ref.read(planStoreProvider).owned();
    if (owned == null) return false;
    // In order of value, for users who have more than one.
    await _set(PlanKind.values.where(owned.contains).firstOrNull);
    return true;
  }

  Future<PurchaseOutcome> buy(PlanKind kind) async {
    final outcome = await ref.read(planStoreProvider).buy(kind);
    if (outcome == PurchaseOutcome.bought) await _set(kind);
    return outcome;
  }

  Future<void> _set(PlanKind? plan) {
    state = plan;
    return ref.read(planCacheProvider).write(plan);
  }
}

/// Prices from the store. Asked again each time a screen needs them.
final plansProvider = FutureProvider.autoDispose<List<Plan>>(
  (ref) => ref.watch(planStoreProvider).plans(),
);
