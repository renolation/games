import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/storage/game_save.dart';
import 'domain/entities/gear.dart';
import 'domain/services/hero_training.dart';
import 'heroes_di.dart';

final heroesControllerProvider = Provider<HeroesController>(
  HeroesController.new,
);

/// Các thao tác nuôi tướng. Trả về false khi chưa đủ điều kiện, lúc đó không có
/// gì thay đổi.
class HeroesController {
  HeroesController(this._ref);

  final Ref _ref;

  HeroTraining get _training => _ref.read(heroTrainingProvider);
  GameSave get _save => _ref.read(gameSaveProvider.notifier);

  /// Lên tối đa [times] cấp, dừng ở trần hoặc khi hết tiền. Trả về số cấp đã
  /// lên.
  int levelUp(String heroId, {int times = 1}) => _save.commit((draft) {
    var hero = draft.read(rosterSlice)[heroId]!;
    var wallet = draft.read(walletSlice);
    var steps = 0;
    while (steps < times &&
        _training.levelBlock(
              hero,
              wallet,
              maxLevel: _ref.read(maxHeroLevelProvider),
            ) ==
            TrainingBlock.none) {
      wallet = wallet.spend(_training.economy.levelCost(hero.level));
      hero = hero.copyWith(level: hero.level + 1);
      steps++;
    }
    if (steps > 0) {
      draft
        ..write(walletSlice, wallet)
        ..update(rosterSlice, (roster) => roster.update(heroId, (_) => hero));
      _ref.read(activityTrackerProvider)(draft, Activity.heroLevel, steps);
    }
    return steps;
  });

  /// Nâng trần cấp; false khi chưa tới trần hoặc thiếu đồ.
  bool breakThrough(String heroId) => _save.commit((draft) {
    final hero = draft.read(rosterSlice)[heroId]!;
    final wallet = draft.read(walletSlice);
    final next = _training.nextBreakthrough(
      hero,
      maxLevel: _ref.read(maxHeroLevelProvider),
    );
    if (next == null || !hero.isAtCap || !wallet.covers(next.cost)) {
      return false;
    }
    draft
      ..write(walletSlice, wallet.spend(next.cost))
      ..update(
        rosterSlice,
        (roster) => roster.update(
          heroId,
          (hero) => hero.copyWith(breakthrough: hero.breakthrough + 1),
        ),
      );
    return true;
  });

  /// Tăng bậc bằng tướng trùng; false khi chưa đủ bản trùng.
  bool starUp(String heroId) => _save.commit((draft) {
    final hero = draft.read(rosterSlice)[heroId]!;
    final copies = _training.nextStarCopies(hero);
    if (copies == null || hero.copies < copies) return false;
    draft.update(
      rosterSlice,
      (roster) => roster.update(
        heroId,
        (hero) =>
            hero.copyWith(stars: hero.stars + 1, copies: hero.copies - copies),
      ),
    );
    return true;
  });

  void equip(String heroId, int gearId) => _save.commit((draft) {
    final item = draft.read(armorySlice).items[gearId]!;
    final slot = _ref.read(heroEconomyProvider).gearTypes[item.typeId]!.slot;
    draft.update(rosterSlice, (roster) => roster.equip(heroId, slot, gearId));
  });

  void unequip(String heroId, GearSlot slot) => _save.commit(
    (draft) =>
        draft.update(rosterSlice, (roster) => roster.unequip(heroId, slot)),
  );

  /// Mặc món tốt nhất đang rảnh cho mọi ô. Trả về số ô đã đổi.
  int equipBest(String heroId) => _save.commit((draft) {
    var roster = draft.read(rosterSlice);
    final upgrades = _ref
        .read(outfitterProvider)
        .upgradesFor(heroId, draft.read(armorySlice), roster);
    for (final MapEntry(:key, :value) in upgrades.entries) {
      roster = roster.equip(heroId, key, value);
    }
    if (upgrades.isNotEmpty) draft.write(rosterSlice, roster);
    return upgrades.length;
  });

  /// Cường hóa thêm một mức; false khi đã tối đa hoặc thiếu vàng.
  bool enhance(int gearId) => _save.commit((draft) {
    final item = draft.read(armorySlice).items[gearId]!;
    final cost = _ref.read(heroEconomyProvider).enhanceCost(item);
    final wallet = draft.read(walletSlice);
    if (cost == null || !wallet.covers(cost)) return false;
    draft
      ..write(walletSlice, wallet.spend(cost))
      ..update(armorySlice, (armory) => armory.enhance(gearId));
    _ref.read(activityTrackerProvider)(draft, Activity.enhance);
    return true;
  });

  /// Bán các món không ai mặc. Trả về số vàng nhận được.
  int sell(Set<int> gearIds) => _save.commit((draft) {
    final armory = draft.read(armorySlice);
    final free = gearIds.difference(draft.read(rosterSlice).wornGear);
    final economy = _ref.read(heroEconomyProvider);
    final gold = free
        .map((id) => armory.items[id])
        .nonNulls
        .fold(0, (sum, item) => sum + economy.sellPrice(item));
    if (gold == 0) return 0;
    draft
      ..write(armorySlice, armory.remove(free))
      ..update(
        walletSlice,
        (wallet) => wallet + ResourceBag({GameResource.gold: gold}),
      );
    return gold;
  });
}
