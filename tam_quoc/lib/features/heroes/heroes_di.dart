import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/hero_traits.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/hero_stats.dart';
import '../battle/domain/entities/lineup.dart';
import '../battle/domain/entities/stat_boost.dart';
import 'data/hero_codecs.dart' as codecs;
import 'domain/entities/gear.dart';
import 'domain/entities/hero_economy.dart';
import 'domain/entities/roster.dart';
import 'domain/entities/roster_hero.dart';
import 'domain/services/hero_training.dart';
import 'domain/services/outfitter.dart';

/// Cho feature khác ghi tướng và trang bị chung một lần với phần của mình.
const rosterSlice = codecs.rosterSlice;
const armorySlice = codecs.armorySlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final heroEconomyProvider = Provider<HeroEconomy>(
  (ref) => throw StateError('heroEconomyProvider must be overridden'),
);

/// Cấp mà hướng dẫn đang dẫn cả đội tới; null khi người chơi tự nâng. App nối
/// với `tutorial`.
final trainGoalProvider = Provider<int?>((ref) => null);

/// Tên người chơi, hiện ở trận đấu. App nối với `profile`.
final playerNameProvider = Provider<String>((ref) => AppStrings.allySide);

final heroTrainingProvider = Provider<HeroTraining>(
  (ref) => HeroTraining(ref.watch(heroEconomyProvider)),
);

final outfitterProvider = Provider<Outfitter>(
  (ref) => Outfitter(ref.watch(heroEconomyProvider).gearTypes),
);

/// Các ô của một tướng đang có món rảnh tốt hơn.
final gearUpgradesProvider = Provider.family<Set<GearSlot>, String>(
  (ref, heroId) => ref
      .watch(outfitterProvider)
      .upgradesFor(heroId, ref.watch(armoryProvider), ref.watch(rosterProvider))
      .keys
      .toSet(),
);

/// Việc nên làm ngay cho một tướng.
typedef HeroTodo = ({bool breakthrough, bool star, bool gear});

final heroTodoProvider = Provider.family<HeroTodo, String>((ref, heroId) {
  final hero = ref.watch(rosterProvider)[heroId]!;
  final training = ref.watch(heroTrainingProvider);
  final next = training.nextBreakthrough(
    hero,
    maxLevel: ref.watch(maxHeroLevelProvider),
  );
  final copies = training.nextStarCopies(hero);
  return (
    breakthrough:
        next != null &&
        hero.isAtCap &&
        ref.watch(walletProvider).covers(next.cost),
    star: copies != null && hero.copies >= copies,
    gear: ref.watch(gearUpgradesProvider(heroId)).isNotEmpty,
  );
});

/// Có tướng trong đội cần chăm.
final hasHeroTodoProvider = Provider<bool>(
  (ref) => ref
      .watch(lineupsProvider)
      .of(LineupKind.campaign)
      .slots
      .values
      .where(ref.watch(rosterProvider).owns)
      .any((id) {
        final todo = ref.watch(heroTodoProvider(id));
        return todo.breakthrough || todo.star || todo.gear;
      }),
);

final rosterProvider = Provider<Roster>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(rosterSlice))),
);

final armoryProvider = Provider<Armory>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(armorySlice))),
);

/// Đồ Giám có quà chưa nhận. App nối vì tướng không biết tới Đồ Giám.
final codexNewsProvider = Provider<bool>((ref) => false);

/// Phần trăm cộng thêm cho mọi tướng của một vai. App nối với Đồ Giám.
final heroBoostProvider = Provider.family<StatBoost, HeroRole>(
  (ref, role) => StatBoost.none,
);

/// Tướng đang có kèm chỉ số, mạnh nhất đứng đầu.
final rosterHeroesProvider = Provider<List<RosterHero>>((ref) {
  final profiles = ref.watch(heroesProvider);
  final armory = ref.watch(armoryProvider);
  final types = ref.watch(heroEconomyProvider).gearTypes;
  final heroes = [
    for (final MapEntry(key: id, value: owned)
        in ref.watch(rosterProvider).heroes.entries)
      // Tướng lạ do bản app mới hơn ghi thì giữ trong file nhưng không hiện.
      if (profiles[id] case final profile?)
        RosterHero(
          profile: profile,
          owned: owned,
          gear: _gearStats(owned, armory, types),
          boost: ref.watch(heroBoostProvider(profile.role)),
        ),
  ];
  return heroes..sort((a, b) {
    final byPower = b.power.compareTo(a.power);
    return byPower != 0 ? byPower : a.id.compareTo(b.id);
  });
});

final rosterHeroProvider = Provider.family<RosterHero?, String>(
  (ref, id) => ref
      .watch(rosterHeroesProvider)
      .where((hero) => hero.id == id)
      .firstOrNull,
);

HeroStats _gearStats(
  OwnedHero hero,
  Armory armory,
  Map<String, GearType> types,
) {
  var total = HeroStats.zero;
  for (final id in hero.gear.values) {
    final item = armory.items[id];
    final type = types[item?.typeId];
    if (item != null && type != null) total += type.statsAt(item.level);
  }
  return total;
}

/// Đội ra trận, theo ô.
class Squad {
  const Squad(this.heroes);

  final Map<int, RosterHero> heroes;

  int get power => heroes.values.fold(0, (sum, hero) => sum + hero.power);
  bool get isEmpty => heroes.isEmpty;

  BattleSide sideNamed(String name) => BattleSide(
    name: name,
    power: power,
    members: [
      for (final MapEntry(key: slot, value: hero) in heroes.entries)
        hero.memberAt(slot),
    ],
  );
}

/// Tướng dùng được cho một đội, mạnh trước. App nối thêm tướng mượn.
final troopsProvider = Provider.family<List<RosterHero>, LineupKind>(
  (ref, kind) => ref.watch(rosterHeroesProvider),
);

/// Phần máu còn lại của các tướng trong một đội; không có là đầy, 0 là đang
/// nghỉ. App nối với chế độ giữ máu qua nhiều trận.
final troopHealthProvider = Provider.family<Map<String, double>, LineupKind>(
  (ref, kind) => const {},
);

final squadProvider = Provider.family<Squad, LineupKind>((ref, kind) {
  final lineup = ref.watch(lineupsProvider).of(kind);
  final health = ref.watch(troopHealthProvider(kind));
  final heroes = {
    for (final hero in ref.watch(troopsProvider(kind)))
      if (health[hero.id] != 0) hero.id: hero,
  };
  return Squad({
    for (final MapEntry(key: slot, value: id) in lineup.slots.entries)
      slot: ?heroes[id],
  });
});

/// Trần cấp chung. App nối với tiến độ ải, vì tướng không biết tới bản đồ.
final maxHeroLevelProvider = Provider<int>(
  (ref) => HeroTraining.maxLevel(isUnlocked: false),
);
