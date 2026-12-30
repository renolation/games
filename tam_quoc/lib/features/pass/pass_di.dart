import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/hero_traits.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/entities/reward.dart';
import '../../core/random/game_random.dart';
import '../../core/storage/game_save.dart';
import '../../core/time/game_day.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/battle_report.dart';
import '../battle/domain/entities/battle_rules.dart';
import '../battle/domain/entities/lineup.dart';
import '../battle/domain/services/hero_growth.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/services/stage_enemies.dart';
import '../heroes/domain/entities/roster.dart';
import '../heroes/domain/entities/roster_hero.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/pass_codecs.dart' as codecs;
import 'domain/entities/pass_buff.dart';
import 'domain/entities/pass_effect.dart';
import 'domain/entities/pass_node.dart';
import 'domain/entities/pass_rules.dart';
import 'domain/entities/pass_run.dart';
import 'domain/services/buff_drawer.dart';
import 'domain/services/pass_enemies.dart';
import 'domain/services/pass_map.dart';

const passSlice = codecs.passSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final passRulesProvider = Provider<PassRules>(
  (ref) => throw StateError('passRulesProvider must be overridden'),
);

final passLogProvider = Provider<PassLog>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(passSlice))),
);

/// Chuyến của kỳ này; null khi chưa lên đường. Chuyến cũ chưa xong thì thôi,
/// quà đã trao ngay lúc qua từng chặng.
final passRunProvider = Provider<PassRun?>((ref) {
  final run = ref.watch(passLogProvider).run;
  if (run == null) return null;
  final now = ref.watch(passRulesProvider).periodOf(ref.watch(todayProvider));
  // Lùi giờ về kỳ trước thì vẫn là chuyến đang có, không được thêm chuyến.
  final isPast = now > run.period || run.period - now > 1;
  return isPast ? null : run;
});

/// Ngày mở chuyến kế.
final nextPassDayProvider = Provider<GameDay>(
  (ref) => ref.watch(passRulesProvider).nextPeriodOf(ref.watch(todayProvider)),
);

final hasPassNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.pass)) &&
      !(ref.watch(passRunProvider)?.isOver ?? false),
);

/// Bản đồ của quan đang đi.
final passMapProvider = Provider<List<List<PassNode>>>((ref) {
  final (seed, pass) = ref.watch(
    passRunProvider.select((run) => (run?.seed ?? 0, run?.pass ?? 0)),
  );
  return PassMap.build(seed, pass);
});

/// Các chặng chọn được ngay lúc này.
final passChoicesProvider = Provider<Set<int>>((ref) {
  final run = ref.watch(passRunProvider);
  if (run == null || run.isOver) return const {};
  if (run.path.isEmpty) return const {0};
  return ref.watch(passMapProvider)[run.path.length - 1][run.path.last].next;
});

/// Tướng đi được chuyến này: của người chơi và một tướng mượn, mạnh trước.
final passTroopsProvider = Provider<List<RosterHero>>((ref) {
  final own = ref.watch(rosterHeroesProvider);
  final run = ref.watch(passRunProvider);
  final guest = ref.watch(heroesProvider)[run?.guestId];
  if (run == null || guest == null || own.any((it) => it.id == guest.id)) {
    return own;
  }
  return [
    ...own,
    RosterHero(
      profile: guest,
      owned: OwnedHero(
        level: run.level,
        breakthrough: HeroGrowth.breakthroughFor(run.level),
      ),
      boost: ref.watch(heroBoostProvider(guest.role)),
    ),
  ]..sort((a, b) => b.power.compareTo(a.power));
});

/// Máu còn lại của từng tướng trong chuyến.
final passHealthProvider = Provider<Map<String, double>>(
  (ref) => ref.watch(passRunProvider)?.health ?? const {},
);

typedef PassFoe = ({PassNode node, BattleSide side});

/// Đội địch giữ một chặng của tầng kế.
final passFoeProvider = Provider.family<PassFoe?, int>((ref, index) {
  final run = ref.watch(passRunProvider);
  if (run == null || run.isOver) return null;
  final rules = ref.watch(passRulesProvider);
  final heroes = ref.watch(heroesProvider);
  final layer = ref.watch(passMapProvider)[run.path.length];
  // Vừa sang tầng hẹp hơn mà màn cũ còn hỏi chặng của tầng trước.
  if (index >= layer.length) return null;
  final node = layer[index];
  if (!node.isBattle) return null;
  final stage = rules.stages[run.pass];
  final members = PassEnemies.build(
    heroes,
    seed: seedOf(run, index),
    level: run.level,
    power:
        run.power *
        stage.power *
        switch (node.kind) {
          NodeKind.elite => rules.elitePower,
          NodeKind.boss => rules.bossPower,
          _ => 1,
        },
    bossId: node.kind == NodeKind.boss ? stage.bossId : null,
  );
  return (
    node: node,
    side: BattleSide(
      name: node.kind == NodeKind.boss
          ? heroes[stage.bossId]!.name
          : AppStrings.stageEnemy(members.first.hero.name),
      power: StageEnemies.powerOf(members),
      members: members,
    ),
  );
});

/// Kỳ Ngộ của một chặng.
final passEventProvider = Provider.family<PassEvent, int>((ref, index) {
  final events = ref.watch(passRulesProvider).events;
  final run = ref.watch(passRunProvider)!;
  return events[seedOf(run, index) % events.length];
});

/// Hạt giống của một chặng ở tầng kế, không đổi khi thoát ra vào lại.
int seedOf(PassRun run, int index, [int salt = 0]) {
  final mixed =
      (run.seed + (run.steps * 31 + index + 1) * 7919 + salt * 104729) *
      2654435761;
  return (mixed & 0xFFFFFFFF) >> 1;
}

/// Bùa đang có gộp thành luật cho đội ta.
SideRules buffSide(PassRules rules, PassRun run) =>
    run.buffs.entries.fold(SideRules.none, (side, entry) {
      final buff = rules.buffs[entry.key];
      return buff == null ? side : side + buff.sides[entry.value - 1];
    });

final passControllerProvider = Provider<PassController>(PassController.new);

class PassController {
  PassController(this._ref);

  final Ref _ref;

  PassRules get _rules => _ref.read(passRulesProvider);
  PassRun get _run => _ref.read(passRunProvider)!;

  /// Lên đường; không làm gì khi kỳ này đã có chuyến.
  void start() {
    if (_ref.read(passRunProvider) != null) return;
    final own = _ref.read(rosterHeroesProvider);
    final seed = _ref.read(randomProvider).nextInt(0x7FFFFFFF);
    final team = own.take(Lineup.maxHeroes).toList();
    final guests = [
      for (final hero in _ref.read(heroesProvider).values)
        if (hero.rarity == Rarity.ssr || hero.rarity == Rarity.sr)
          if (!own.any((it) => it.id == hero.id)) hero.id,
    ];
    final log = _ref.read(passLogProvider);
    final run = PassRun(
      period: _rules.periodOf(_ref.read(todayProvider)),
      seed: seed,
      power: team.fold(0, (sum, it) => sum + it.power),
      level: team.fold(
        1,
        (top, it) => it.owned.level > top ? it.owned.level : top,
      ),
      guestId: guests.isEmpty
          ? own.first.id
          : guests[GameRandom(seed).nextInt(guests.length)],
      previousBest: log.best,
      rerolls: _rules.rerolls,
    );
    _write((draft) => run);
  }

  /// Trận ở chặng [index]; null khi đội trống.
  BattleMission? mission(int index) {
    final squad = _ref.read(squadProvider(LineupKind.pass));
    final foe = _ref.read(passFoeProvider(index));
    if (foe == null || squad.isEmpty) return null;
    final run = _run;
    return BattleMission(
      title: AppStrings.passTitle(run.pass + 1, _rules.stages[run.pass].name),
      ally: squad.sideNamed(_ref.read(playerNameProvider)),
      enemy: foe.side,
      seed: seedOf(run, index, 1),
      rules: BattleRules(
        ally:
            buffSide(_rules, run) +
            SideRules(
              healthRatios: {
                for (final MapEntry(key: slot, value: hero)
                    in squad.heroes.entries)
                  slot: run.healthOf(hero.id),
              },
            ),
      ),
      settle: (report) => _settle(index, foe.node.kind, report),
    );
  }

  BattleOutcome _settle(int index, NodeKind kind, BattleReport report) {
    var run = _run.copyWith(health: {..._run.health, ..._healthAfter(report)});
    var reward = Reward.none;
    if (report.isWin) {
      for (final MapEntry(key: id, value: level) in run.buffs.entries) {
        final buff = _rules.buffs[id];
        if (buff != null && buff.healsAfterWin) {
          run = run.heal(buff.values[level - 1] / 100);
        }
      }
      run = run.copyWith(wins: run.wins + 1);
      (run, reward) = _advance(run, index);
      if (!run.isOver) run = _offer(run, kind, index);
    } else if (_isDefeated(run)) {
      run = run.copyWith(isOver: true);
    }
    _write((draft) {
      _ref.read(rewardGranterProvider).grant(draft, reward);
      _ref.read(activityTrackerProvider)(draft, Activity.pass);
      return run;
    });
    return BattleOutcome(
      reward: reward,
      leaveLabel: AppStrings.backToMap,
      reportRoute: run.isOver
          ? AppRoutes.passEnd
          : report.isWin
          ? AppRoutes.passBuff
          : null,
    );
  }

  Map<String, double> _healthAfter(BattleReport report) => {
    for (final unit in report.units)
      if (!unit.isEnemy)
        unit.member.hero.id: unit.last.health <= 0
            ? 0
            : (unit.last.health / unit.last.maxHealth).clamp(0.01, 1),
  };

  /// Không còn ai đứng được.
  bool _isDefeated(PassRun run) =>
      _ref.read(passTroopsProvider).every((hero) => run.hasFallen(hero.id));

  /// Qua một chặng: quân công, và quà trùm khi hết quan.
  (PassRun, Reward) _advance(PassRun run, int index) {
    final stage = _rules.stages[run.pass];
    final isBoss = run.path.length == PassRules.layers - 1;
    return (
      run
          .advance(index, passes: _rules.stages.length)
          .copyWith(merit: run.merit + stage.merit),
      Reward(resources: ResourceBag({GameResource.merit: stage.merit})) +
          (isBoss ? stage.gift : Reward.none),
    );
  }

  PassRun _offer(PassRun run, NodeKind kind, int index, {List<int>? odds}) =>
      run.copyWith(
        offer: BuffDrawer.draw(
          _rules.buffs.values,
          run.buffs,
          odds: odds ?? _rules.tierOdds[kind]!,
          random: GameRandom(seedOf(run, index, 2)),
        ),
      );

  void reroll() {
    final run = _run;
    if (run.rerolls == 0 || run.offer.isEmpty) return;
    final tiers = {for (final id in run.offer) _rules.buffs[id]?.tier};
    final next = BuffDrawer.draw(
      _rules.buffs.values,
      run.buffs,
      // Giữ đúng các bậc của lượt rút cũ, để đổi không làm bùa kém đi.
      odds: [for (final tier in BuffTier.values) tiers.contains(tier) ? 1 : 0],
      random: GameRandom(seedOf(run, run.rerolls, 3)),
      except: run.offer.toSet(),
    );
    _write((_) => run.copyWith(offer: next, rerolls: run.rerolls - 1));
  }

  void takeBuff(String id) {
    if (_run.offer.contains(id)) _write((_) => _run.take(id));
  }

  /// Bỏ qua một trận nhờ lối tắt. Không được bùa.
  bool skipBattle(int index) {
    final node = _ref.read(passMapProvider)[_run.path.length][index];
    if (_run.skips == 0 || node.kind != NodeKind.battle) return false;
    return _leave(_run.copyWith(skips: _run.skips - 1), index);
  }

  /// Nghỉ ở trạm: hồi cả đội, hoặc gọi [reviveId] dậy.
  bool rest(int index, {String? reviveId}) => _leave(
    reviveId == null
        ? _run.heal(_rules.restHeal / 100)
        : _run.revive(reviveId, _rules.restRevive / 100),
    index,
  );

  /// Chọn một lối trong Kỳ Ngộ; false khi thiếu quân công.
  bool choose(int index, PassEffect effect) => _leave(
    _run.apply(effect, _teamIds),
    index,
    cost: effect.merit < 0 ? -effect.merit : 0,
    bonus: effect.merit > 0 ? effect.merit : 0,
    buff: effect.buff,
  );

  /// Rời một chặng không đánh.
  bool leave(int index) => _leave(_run, index);

  bool _leave(
    PassRun before,
    int index, {
    int cost = 0,
    int bonus = 0,
    BuffTier? buff,
  }) {
    if (!_canPay(cost)) return false;
    var (run, reward) = _advance(before, index);
    if (buff != null) {
      run = _offer(run, NodeKind.event, index, odds: _oddsFor(buff));
    }
    if (bonus > 0) {
      reward += Reward(resources: ResourceBag({GameResource.merit: bonus}));
      run = run.copyWith(merit: run.merit + bonus);
    }
    _write((draft) {
      _pay(draft, cost);
      _ref.read(rewardGranterProvider).grant(draft, reward);
      return run;
    });
    return true;
  }

  /// Mua ở Thương Nhân; false khi thiếu quân công.
  bool buyGood(int index, int good, {String? reviveId}) {
    final (:price, :effect) = _rules.merchant[good];
    if (_run.bought.contains(good) || !_canPay(price)) return false;
    var run = _run.apply(effect, _teamIds);
    if (effect.revive > 0) {
      if (reviveId == null) return false;
      run = run.revive(reviveId, effect.revive / 100);
    }
    run = run.copyWith(bought: {...run.bought, good});
    if (effect.buff case final tier?) {
      run = _offer(run, NodeKind.merchant, index, odds: _oddsFor(tier));
    }
    _write((draft) {
      _pay(draft, price);
      return run;
    });
    return true;
  }

  static List<int> _oddsFor(BuffTier tier) => [
    for (final it in BuffTier.values) it == tier ? 1 : 0,
  ];

  /// Bỏ chuyến. Quà của các chặng đã qua đã nằm trong túi.
  void abandon() => _write((_) => _run.copyWith(isOver: true));

  /// Đổi một món bằng quân công; false khi hết lượt tuần này hoặc thiếu.
  bool buyOffer(PassOffer offer) {
    final week = _ref.read(todayProvider).week;
    if (_ref.read(passLogProvider).boughtIn(week, offer.key) >= offer.limit ||
        !_canPay(offer.price)) {
      return false;
    }
    final reward = _ref.read(bountyRewardProvider)(offer.bounty);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      _pay(draft, offer.price);
      draft.update(passSlice, (log) => log.buy(week, offer.key));
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return true;
  }

  List<String> get _teamIds => [
    for (final hero in _ref.read(squadProvider(LineupKind.pass)).heroes.values)
      hero.id,
  ];

  bool _canPay(int price) =>
      _ref.read(walletProvider)[GameResource.merit] >= price;

  void _pay(SaveDraft draft, int price) {
    if (price == 0) return;
    draft.update(
      walletSlice,
      (wallet) => wallet.spend(ResourceBag({GameResource.merit: price})),
    );
  }

  void _write(PassRun Function(SaveDraft draft) change) =>
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        final run = change(draft);
        draft.update(passSlice, (log) => log.withRun(run));
      });
}
