import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/bounty.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_member.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/battle_report.dart';
import '../battle/domain/entities/battle_rules.dart';
import '../battle/domain/entities/lineup.dart';
import '../battle/domain/services/battle_stats.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/services/stage_enemies.dart';
import '../heroes/domain/entities/roster_hero.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/daily_boss_codecs.dart' as codecs;
import 'domain/entities/daily_boss.dart';
import 'domain/services/boss_team.dart';

const dailyBossSlice = codecs.dailyBossSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final dailyBossRulesProvider = Provider<DailyBossRules>(
  (ref) => throw StateError('dailyBossRulesProvider must be overridden'),
);

/// Thứ trong tuần của hôm nay, 0 là thứ Hai.
final bossWeekdayProvider = Provider<int>(
  (ref) => ref.watch(todayProvider).weekday,
);

final dailyBossLogProvider = Provider<DailyBossLog>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(dailyBossSlice))),
);

const _turnKey = 'boss';
const _bestKey = 'bossBest';
const _tierKey = 'bossTier';

typedef BossDay = ({int turns, int best, int tier});

/// Lượt còn lại, điểm cao nhất và mốc đã nhận quà hôm nay.
final bossDayProvider = Provider<BossDay>((ref) {
  final daily = ref.watch(dailyProvider);
  return (
    turns: max(0, ref.watch(dailyBossRulesProvider).turns - daily.of(_turnKey)),
    best: daily.of(_bestKey),
    tier: daily.of(_tierKey),
  );
});

final hasBossNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.dailyBoss)) &&
      ref.watch(bossDayProvider).turns > 0,
);

/// Năm tướng mạnh nhất, thước đo sức của người chơi.
final _strongestProvider = Provider<List<BattleMember>>(
  (ref) => [
    for (final hero in ref.watch(rosterHeroesProvider).take(Lineup.maxHeroes))
      hero.memberAt(1),
  ],
);

/// Lực chiến mà các mốc sát thương tính theo.
final bossPowerProvider = Provider<int>(
  (ref) => BossTeam.powerOf(ref.watch(_strongestProvider)),
);

/// Người mở màn: người được chọn nếu còn trong đội, không thì người mạnh nhất.
final bossOpenerProvider = Provider<RosterHero?>((ref) {
  final team = ref.watch(squadProvider(LineupKind.trial)).heroes.values;
  final chosen = ref.watch(dailyBossLogProvider).openerId;
  return team.where((hero) => hero.id == chosen).firstOrNull ??
      (team.toList()..sort((a, b) => b.power - a.power)).firstOrNull;
});

final dailyBossControllerProvider = Provider<DailyBossController>(
  DailyBossController.new,
);

class DailyBossController {
  DailyBossController(this._ref);

  final Ref _ref;

  void chooseOpener(String heroId) => _ref
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(
          dailyBossSlice,
          (log) => log.copyWith(openerId: heroId),
        ),
      );

  /// Trận tính điểm với trùm hôm nay; null khi hết lượt.
  BattleMission? scoredMission() => _ref.read(bossDayProvider).turns == 0
      ? null
      : _mission(_ref.read(bossWeekdayProvider), isPractice: false);

  /// Đánh nháp với trùm của bất kỳ ngày nào.
  BattleMission practiceMission(int weekday) =>
      _mission(weekday, isPractice: true);

  BattleMission _mission(int weekday, {required bool isPractice}) {
    final rules = _ref.read(dailyBossRulesProvider);
    final boss = rules.bosses[weekday];
    final heroes = _ref.read(heroesProvider);
    final squad = _ref.read(squadProvider(LineupKind.trial));
    final openerId = _ref.read(bossOpenerProvider)?.id;
    final enemies = BossTeam.build(
      boss,
      heroes,
      health: rules.health,
      strongest: _ref.read(_strongestProvider),
    );
    return BattleMission(
      title: AppStrings.dailyBoss,
      ally: squad.sideNamed(_ref.read(playerNameProvider)),
      enemy: BattleSide(
        name: heroes[boss.heroId]!.name,
        power: StageEnemies.powerOf(enemies),
        members: enemies,
      ),
      rules: boss.rules.withAlly(
        SideRules(
          openerSlot: squad.heroes.entries
              .where((entry) => entry.value.id == openerId)
              .firstOrNull
              ?.key,
        ),
      ),
      ruleText: boss.hint,
      settle: (report) => BattleOutcome(
        reportRoute: AppRoutes.dailyBossResult,
        reportArgument: _settle(boss, report, isPractice: isPractice),
      ),
    );
  }

  DailyBossResult _settle(
    DailyBoss boss,
    BattleReport report, {
    required bool isPractice,
  }) {
    final rules = _ref.read(dailyBossRulesProvider);
    final power = _ref.read(bossPowerProvider);
    final day = _ref.read(bossDayProvider);
    final previous = _ref.read(dailyBossLogProvider).records[boss.heroId] ?? 0;
    final target = report.units.indexWhere((unit) => unit.isBoss);
    final damage = BattleStats.netDamageTo(report, target);
    final reached = rules.tierFor(boss, damage, power);
    final tier = isPractice ? reached : max(reached, day.tier);

    var bounty = Reward.none;
    if (!isPractice) {
      final toReward = _ref.read(bountyRewardProvider);
      for (final Bounty gift in [
        for (final it in rules.tiers.sublist(day.tier, tier)) it.bounty,
      ]) {
        bounty += toReward(gift);
      }
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        final mark = _ref.read(dailyMarkerProvider);
        mark(draft, _turnKey);
        if (damage > day.best) mark(draft, _bestKey, damage - day.best);
        if (tier > day.tier) mark(draft, _tierKey, tier - day.tier);
        _ref.read(activityTrackerProvider)(draft, Activity.dailyBoss);
        if (damage > previous) {
          draft.update(
            dailyBossSlice,
            (log) =>
                log.copyWith(records: {...log.records, boss.heroId: damage}),
          );
        }
        _ref.read(rewardGranterProvider).grant(draft, bounty);
      });
    }

    final dealt = BattleStats.damageDealt(report);
    final own = [
      for (final (index, unit) in report.units.indexed)
        if (!unit.isEnemy) (unit.member.hero.id, dealt[index] ?? 0),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final total = own.fold(0.0, (sum, row) => sum + row.$2);
    return DailyBossResult(
      boss: boss,
      damage: damage,
      previousBest: previous,
      shares: [
        for (final (id, amount) in own)
          (id, total == 0 ? 0 : (amount / total * 100).round()),
      ],
      isPractice: isPractice,
      tierBefore: isPractice ? tier : day.tier,
      tier: tier,
      reward: bounty,
      missing: tier == rules.tiers.length
          ? null
          : max(0, rules.damageFor(boss, tier + 1, power) - damage),
    );
  }
}
