import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/hero_traits.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/stat_boost.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/codex_codecs.dart' as codecs;
import 'domain/entities/codex_rules.dart';
import 'domain/services/codex_bonuses.dart';

const codexSlice = codecs.codexSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final codexRulesProvider = Provider<CodexRules>(
  (ref) => throw StateError('codexRulesProvider must be overridden'),
);

/// Cấp của từng duyên; 0 là còn thiếu người.
final bondLevelsProvider = Provider<Map<String, int>>((ref) {
  final rules = ref.watch(codexRulesProvider);
  final roster = ref.watch(rosterProvider);
  return {
    for (final bond in rules.bonds)
      bond.id: CodexBonuses.bondLevel(
        rules,
        bond,
        (id) => roster[id]?.stars ?? 0,
      ),
  };
});

final factionProgressProvider = Provider<Map<Faction, FactionProgress>>((ref) {
  final rules = ref.watch(codexRulesProvider);
  final roster = ref.watch(rosterProvider);
  final heroes = ref.watch(heroesProvider).values;
  return {
    for (final faction in Faction.values)
      faction: CodexBonuses.factionProgress(
        rules,
        owned: heroes
            .where((it) => it.faction == faction && roster.owns(it.id))
            .length,
        total: heroes.where((it) => it.faction == faction).length,
      ),
  };
});

/// Phần trăm Đồ Giám cộng cho tướng vai này; null là phần cả đội cùng được.
final codexBoostProvider = Provider.family<StatBoost, HeroRole?>(
  (ref, role) => CodexBonuses.total(
    ref.watch(codexRulesProvider),
    bondLevels: ref.watch(bondLevelsProvider),
    factions: ref.watch(factionProgressProvider),
    role: role,
  ),
);

/// Tướng đã gặp mà chưa nhận quà.
final waitingGiftsProvider = Provider<Set<String>>((ref) {
  final claimed = ref.watch(
    gameSaveProvider.select((save) => save.read(codexSlice)),
  );
  final roster = ref.watch(rosterProvider);
  return {
    for (final id in ref.watch(heroesProvider).keys)
      if (roster.owns(id) && !claimed.contains(id)) id,
  };
});

final codexControllerProvider = Provider<CodexController>(CodexController.new);

class CodexController {
  CodexController(this._ref);

  final Ref _ref;

  int giftOf(String heroId) => _ref
      .read(codexRulesProvider)
      .gifts[_ref.read(heroesProvider)[heroId]!.rarity]!;

  /// Nhận quà của [heroIds]; tướng nào không còn quà thì bỏ qua.
  Reward claim(Set<String> heroIds) {
    final waiting = _ref.read(waitingGiftsProvider).intersection(heroIds);
    if (waiting.isEmpty) return Reward.none;
    final reward = Reward(
      resources: ResourceBag({
        GameResource.jade: waiting.fold(0, (sum, id) => sum + giftOf(id)),
      }),
    );
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(codexSlice, (claimed) => {...claimed, ...waiting});
      _ref.read(rewardGranterProvider).grant(draft, reward);
      _ref.read(activityTrackerProvider)(draft, Activity.codex);
    });
    return reward;
  }
}
