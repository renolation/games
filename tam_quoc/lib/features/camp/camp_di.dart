import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/entities/reward.dart';
import '../campaign/campaign_di.dart';
import '../heroes/domain/entities/gear.dart';
import '../inventory/inventory_di.dart';
import 'data/camp_codecs.dart' as codecs;
import 'domain/entities/camp.dart';
import 'domain/entities/shop_stock.dart';

const campSlice = codecs.campSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final campRulesProvider = Provider<CampRules>(
  (ref) => throw StateError('campRulesProvider must be overridden'),
);

final shopStockProvider = Provider<ShopStock>(
  (ref) => throw StateError('shopStockProvider must be overridden'),
);

/// Trú Địa lúc này; tự cập nhật khi công trình đang nâng xong.
final campProvider = Provider<CampState>((ref) {
  final now = ref.watch(clockProvider)();
  final camp = ref
      .watch(gameSaveProvider.select((save) => save.read(campSlice)))
      .at(now);
  if (camp.work case final work?) {
    final timer = Timer(work.left(now), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return camp;
});

/// Hàng hôm nay, giá đã bớt theo cấp Cửa Hàng.
final shopShelvesProvider = Provider<List<List<ShopOffer>>>(
  (ref) => ref
      .watch(shopStockProvider)
      .on(
        ref.watch(todayProvider),
        discount: ref
            .watch(campRulesProvider)
            .discountAt(ref.watch(campProvider).levelOf(Building.shop)),
      ),
);

String _shopKey(String offer) => 'shop.$offer';

/// Theo [ShopOffer.key].
final isSoldProvider = Provider.family<bool, String>(
  (ref, offer) => ref.watch(dailyProvider).has(_shopKey(offer)),
);

/// Có công trình nâng được ngay.
final hasCampNewsProvider = Provider<bool>((ref) {
  if (!ref.watch(featureOpenProvider(GameFeature.camp))) return false;
  final camp = ref.watch(campProvider);
  if (camp.work != null) return false;
  final rules = ref.watch(campRulesProvider);
  final wallet = ref.watch(walletProvider);
  final cleared = ref.watch(campaignProvider).normalCleared;
  return Building.values.any((building) {
    final level = camp.levelOf(building);
    return level < CampRules.maxLevel &&
        rules.needsFor(building, camp, cleared).every((need) => need.isMet) &&
        wallet.covers(rules.costOf(building, level));
  });
});

enum BuildResult { started, finished, notReady, notEnough }

enum ForgeResult { done, notEnough, noBlueprints }

final campControllerProvider = Provider<CampController>(CampController.new);

class CampController {
  CampController(this._ref);

  final Ref _ref;

  BuildResult build(Building building) {
    final now = _ref.read(clockProvider)();
    return _ref.read(gameSaveProvider.notifier).commit((draft) {
      final camp = draft.read(campSlice).at(now);
      final rules = _ref.read(campRulesProvider);
      final level = camp.levelOf(building);
      final cleared = _ref.read(campaignProvider).normalCleared;
      if (camp.work != null ||
          level >= CampRules.maxLevel ||
          rules.needsFor(building, camp, cleared).any((need) => !need.isMet)) {
        return BuildResult.notReady;
      }
      final cost = rules.costOf(building, level);
      final wallet = draft.read(walletSlice);
      if (!wallet.covers(cost)) return BuildResult.notEnough;
      final next = camp.build(building, rules, now);
      draft
        ..write(walletSlice, wallet.spend(cost))
        ..write(campSlice, next);
      _ref.read(activityTrackerProvider)(draft, Activity.build);
      return next.work == null ? BuildResult.finished : BuildResult.started;
    });
  }

  /// Ghi lại việc đã xong và sửa mốc giờ nếu giờ máy từng bị chỉnh.
  void settle() {
    final now = _ref.read(clockProvider)();
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      final camp = draft.read(campSlice);
      if (camp.work != null) draft.write(campSlice, camp.at(now));
    });
    _ref.invalidate(campProvider);
  }

  bool canForge(GearType type) =>
      _ref.read(campProvider).levelOf(Building.forge) >= forgeLevelOf(type);

  int forgeLevelOf(GearType type) =>
      _ref.read(campRulesProvider).forgeLevels[type.quality.index];

  static ResourceBag costOf(GearType type) => ResourceBag({
    GameResource.ember: type.ember,
    GameResource.gold: type.gold,
  });

  ForgeResult forge(GearType type) =>
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        final cost = costOf(type);
        final wallet = draft.read(walletSlice);
        final bag = draft.read(bagSlice);
        if (bag.countOf(ItemKind.blueprint) < type.blueprints) {
          return ForgeResult.noBlueprints;
        }
        if (!canForge(type) || !wallet.covers(cost)) {
          return ForgeResult.notEnough;
        }
        draft
          ..write(walletSlice, wallet.spend(cost))
          ..write(bagSlice, bag.addItem(ItemKind.blueprint, -type.blueprints));
        _ref.read(rewardGranterProvider).grant(draft, Reward(gear: [type.id]));
        _ref.read(activityTrackerProvider)(draft, Activity.forge);
        return ForgeResult.done;
      });

  /// Mua một món; false khi thiếu tiền hoặc hôm nay đã mua.
  bool buy(ShopOffer offer) => _ref.read(gameSaveProvider.notifier).commit((
    draft,
  ) {
    final wallet = draft.read(walletSlice);
    if (_ref.read(isSoldProvider(offer.key)) || !wallet.covers(offer.price)) {
      return false;
    }
    draft.write(walletSlice, wallet.spend(offer.price));
    _ref.read(dailyMarkerProvider)(draft, _shopKey(offer.key));
    _ref.read(rewardGranterProvider).grant(draft, offer.reward);
    _ref.read(activityTrackerProvider)(draft, Activity.shop);
    return true;
  });
}
