import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/day_change.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_feature.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/arena/arena_di.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/battle/domain/services/team_picker.dart';
import 'package:tam_quoc/features/camp/camp_di.dart';
import 'package:tam_quoc/features/camp/domain/entities/camp.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/daily_boss/daily_boss_di.dart';
import 'package:tam_quoc/features/dispatch/dispatch_di.dart';
import 'package:tam_quoc/features/dispatch/domain/services/dispatch_crew.dart';
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/heroes_controller.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/inventory_controller.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';
import 'package:tam_quoc/features/pass/pass_di.dart';
import 'package:tam_quoc/features/puzzle/domain/services/puzzle_solver.dart';
import 'package:tam_quoc/features/puzzle/puzzle_di.dart';
import 'package:tam_quoc/features/quests/quests_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';
import 'package:tam_quoc/features/welfare/welfare_di.dart';

import '../support/fakes.dart';
import '../support/pass_traveller.dart';

/// Người chơi giả nhiều ngày trên đúng luật và số liệu của game, không xem
/// video. Bắt lỗi "kẹt cả tuần" mà chơi thử vài phút không thấy.
///
/// Xem bảng tiến độ: `flutter test test/pacing --dart-define=DAYS=60`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const days = int.fromEnvironment('DAYS', defaultValue: 14);

  /// [hours] là giờ mở app trong ngày; [isBusy] là người chỉ đánh ải và nhận
  /// treo máy, bỏ qua các khu khác.
  Future<List<int>> live({
    required int luck,
    required List<int> hours,
    bool isBusy = false,
  }) async {
    rootBundle.clear();
    var now = DateTime(2026, 5, 4, hours.first);
    final game = ProviderContainer(
      overrides: [
        ...await testOverrides(isNewcomer: true),
        randomProvider.overrideWithValue(GameRandom(luck)),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    final random = GameRandom(luck * 7919);
    int cleared() => game
        .read(campaignProvider)
        .cleared
        .values
        .fold(0, (sum, count) => sum + count);
    bool isOpen(GameFeature feature) => game.read(featureOpenProvider(feature));

    /// Mười tướng rút lần đầu nằm trong hướng dẫn; quà của các mục hướng dẫn
    /// được phát cùng lúc cho gọn.
    void startUp() {
      final recruit = game.read(recruitControllerProvider)
        ..draw(RecruitStand.premium, 1);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => game
                .read(rewardGranterProvider)
                .grant(
                  draft,
                  Reward.fromJson(const {
                    'recruitOrder': 10,
                    'jade': 200,
                    'gold': 11000,
                    'exp': 12000,
                    'breakthroughPill': 10,
                    'ember': 2,
                  }),
                ),
          );
      recruit.draw(RecruitStand.premium, 10);
    }

    void pickTeam() {
      final roster = game.read(rosterProvider).heroes;
      final heroes = game.read(heroesProvider);
      final power = {
        for (final id in roster.keys)
          id: heroes[id]!.rarity.index * 3 + roster[id]!.stars * 2,
      };
      // Đội có cấp giữ chỗ, chỉ đổi khi tướng mới hơn hẳn.
      for (final id
          in game.read(lineupsProvider).of(LineupKind.campaign).slots.values) {
        power[id] = power[id]! + 3;
      }
      final best = roster.keys.toList()
        ..sort((a, b) => power[b]!.compareTo(power[a]!));
      final front = best.where((id) => heroes[id]!.role == HeroRole.guardian);
      final team = {if (front.isNotEmpty) front.first, ...best}.take(5);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              lineupsSlice,
              (lineups) => lineups.withLineup(
                LineupKind.campaign,
                const Lineup().fill([for (final id in team) heroes[id]!]),
              ),
            ),
          );
    }

    /// Mua thứ đang chặn đột phá; ngọc dư thì đổi lệnh chiêu mộ.
    void shopFor(ResourceBag? need) {
      if (!isOpen(GameFeature.camp)) return;
      final camp = game.read(campControllerProvider);
      for (final offer in game.read(shopShelvesProvider).expand((it) => it)) {
        final wallet = game.read(walletProvider);
        final gives = offer.reward.resources;
        final missing = need == null
            ? ResourceBag.empty
            : wallet.missingFor(need);
        final isWanted = [
          GameResource.ember,
          GameResource.breakthroughPill,
        ].any((it) => gives[it] > 0 && missing[it] > 0);
        final isOrder =
            gives[GameResource.recruitOrder] > 0 &&
            offer.price[GameResource.jade] > 0;
        if (isWanted || isOrder) camp.buy(offer);
      }
    }

    /// Rèn món tốt hơn món đang mặc, chừa vàng và tinh hỏa cho đột phá.
    void forgeFor(List<String> team) {
      if (!isOpen(GameFeature.camp)) return;
      final camp = game.read(campControllerProvider);
      final types = game.read(heroEconomyProvider).gearTypes.values.toList()
        ..sort((a, b) => b.power.compareTo(a.power));
      for (final id in team) {
        for (final slot in GearSlot.values) {
          final worn = game.read(rosterProvider)[id]!.gear[slot];
          final now = worn == null
              ? 0
              : game
                    .read(heroEconomyProvider)
                    .gearTypes[game.read(armoryProvider).items[worn]!.typeId]!
                    .power;
          final wallet = game.read(walletProvider);
          final better = types.where(
            (type) =>
                type.slot == slot &&
                type.power > now &&
                camp.canForge(type) &&
                wallet[GameResource.gold] > type.gold * 3 &&
                wallet[GameResource.ember] > type.ember + 60,
          );
          if (better.isNotEmpty) camp.forge(better.first);
        }
        game.read(heroesControllerProvider).equipBest(id);
      }
    }

    void grow({bool keepsTeam = false}) {
      final care = game.read(heroesControllerProvider);
      final bag = game.read(inventoryControllerProvider);
      for (final kind in [ItemKind.stageChest, ItemKind.gearChest]) {
        final count = game.read(bagProvider).countOf(kind);
        if (count > 0) bag.openChests(kind, count);
      }
      for (final pile in game.read(shardPilesProvider)) {
        bag.merge(pile.heroId);
      }
      if (!keepsTeam) pickTeam();
      final team = game
          .read(lineupsProvider)
          .of(LineupKind.campaign)
          .slots
          .values
          .toList();
      for (final id in team) {
        while (care.starUp(id)) {}
        care.equipBest(id);
      }
      int levelOf(String id) => game.read(rosterProvider)[id]!.level;
      for (var hasGrown = true; hasGrown;) {
        team.sort((a, b) => levelOf(a).compareTo(levelOf(b)));
        hasGrown = team.any(
          (id) => care.levelUp(id) > 0 || care.breakThrough(id),
        );
      }
      final roster = game.read(rosterProvider);
      final prices = game.read(heroEconomyProvider).breakthroughs;
      ResourceBag? next;
      for (final id in team) {
        final hero = roster[id]!;
        if (hero.breakthrough >= prices.length) continue;
        next = prices[hero.breakthrough].cost;
        if (hero.isAtCap) break;
      }
      shopFor(next);
      forgeFor(team);
      // Để dành đủ cho cả đội đột phá rồi mới đem vàng thừa đi cường hóa.
      final reserve = 30000 + 3 * (next?[GameResource.gold] ?? 0);
      for (final id in team) {
        for (final gear in game.read(rosterProvider)[id]!.gear.values) {
          if (game.read(walletProvider)[GameResource.gold] < reserve) return;
          care.enhance(gear);
        }
      }
    }

    bool fight(BattleMission? mission) {
      if (mission == null) return false;
      final report = BattleEngine.run(
        allies: mission.ally.members,
        enemies: mission.enemy.members,
        seed: mission.seed ?? random.nextInt(1 << 30),
        rules: mission.rules,
      );
      mission.settle(report);
      return report.isWin;
    }

    /// Kẹt mà còn dư của thì nuôi thêm dự bị rồi bấm Ra Trận Nhanh.
    void tryOtherTeam() {
      final care = game.read(heroesControllerProvider);
      final heroes = game.read(heroesProvider);
      final roster = game.read(rosterProvider).heroes;
      int worth(String id) =>
          heroes[id]!.rarity.index * 3 + roster[id]!.stars * 2;
      final bench = roster.keys.toList()
        ..sort((a, b) => worth(b).compareTo(worth(a)));
      for (final id in bench.take(TeamPicker.poolSize)) {
        while (care.starUp(id)) {}
        while (game.read(walletProvider)[GameResource.gold] > 400000 &&
            (care.levelUp(id) > 0 || care.breakThrough(id))) {}
      }
      final owned = {
        for (final hero in game.read(rosterHeroesProvider)) hero.id: hero,
      };
      final picker = TeamPicker(
        shape: game.read(lineupsProvider).of(LineupKind.campaign).shape,
        memberAt: (hero, slot) => owned[hero.id]!.memberAt(slot),
        rivals: game.read(upcomingRivalsProvider),
      );
      final lineup = picker.pick([
        for (final hero in owned.values) hero.profile,
      ]);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              lineupsSlice,
              (all) => all.withLineup(LineupKind.campaign, lineup),
            ),
          );
      grow(keepsTeam: true);
    }

    /// Đánh từng độ khó tới khi thua ba trận, bắt đầu từ mức Thường.
    void pushStages() {
      final campaign = game.read(campaignControllerProvider);
      for (final difficulty in Difficulty.values) {
        if (!game.read(campaignProvider).isDifficultyOpen(difficulty)) continue;
        campaign.selectDifficulty(difficulty);
        for (var losses = 0; losses < 3;) {
          final mission = campaign.nextMission();
          if (mission == null) break;
          if (fight(mission)) {
            grow(keepsTeam: true);
          } else if (++losses == 2 && difficulty == Difficulty.normal) {
            tryOtherTeam();
          }
        }
      }
      campaign.selectDifficulty(Difficulty.normal);
    }

    void visitTown() {
      final welfare = game.read(welfareControllerProvider)
        ..sign()
        ..claimLogin();
      for (var i = 0; i < 5; i++) {
        welfare.openChest(i);
      }
      game.read(mailControllerProvider).claimAll();
      if (isOpen(GameFeature.tower)) {
        while (fight(game.read(towerControllerProvider).nextMission())) {}
        while (game.read(towerControllerProvider).sweep() != null) {}
      }
      if (isOpen(GameFeature.pass) && game.read(passRunProvider) == null) {
        travelPass(game);
        for (final offer in game.read(passRulesProvider).shop) {
          while (game.read(passControllerProvider).buyOffer(offer)) {}
        }
      }
      if (isOpen(GameFeature.dailyBoss)) {
        while (fight(game.read(dailyBossControllerProvider).scoredMission())) {}
      }
      if (isOpen(GameFeature.arena)) {
        final arena = game.read(arenaControllerProvider)..enter();
        for (var i = 0; i < 6; i++) {
          final season = game.read(arenaSeasonProvider);
          if (season == null) break;
          fight(
            arena.missionAgainst(
              season.seatAt(season.rank > 1 ? season.rank - 1 : 2),
            ),
          );
        }
      }
      if (isOpen(GameFeature.dispatch)) {
        final dispatch = game.read(dispatchControllerProvider)..claim();
        for (final job in game.read(openJobsProvider).reversed) {
          final crew = DispatchCrew.pick(job, game.read(freeHeroesProvider));
          if (crew != null) {
            dispatch.send(job, [for (final hero in crew) hero.id]);
          }
        }
      }
      if (isOpen(GameFeature.puzzle)) {
        // Mỗi ngày thử 20 cách xếp, nản thì mai làm tiếp.
        final rules = game.read(puzzleRulesProvider);
        final puzzles = game.read(puzzleControllerProvider);
        for (var i = 0; i < 20; i++) {
          final index = game.read(puzzleLogProvider).openIn(rules).firstOrNull;
          if (index == null) break;
          final plans = PuzzleSolver.plansOf(rules.puzzles[index]).toList();
          final tried = game.read(puzzleLogProvider).of(index).losses;
          fight(puzzles.mission(index, plans[tried * 7919 % plans.length]));
        }
        puzzles.claim();
      }
      if (isOpen(GameFeature.camp)) {
        Building.values.forEach(game.read(campControllerProvider).build);
      }
      final quests = game.read(questControllerProvider);
      for (final kind in QuestBoardKind.values) {
        for (final row in game.read(questBoardProvider(kind)).rows) {
          quests.claim(kind, row.key);
        }
        for (var chest = 0; chest < 5; chest++) {
          quests.openChest(kind, chest);
        }
      }
      for (final milestone in game.read(milestonesProvider)) {
        game.read(campaignControllerProvider).claimMilestone(milestone);
      }
    }

    startUp();
    final log = <int>[];
    final states = <String>[];
    final chapterDays = {for (final it in Difficulty.values) it: <int>[]};
    for (var day = 0; day < days; day++) {
      for (final hour in hours) {
        now = DateTime(2026, 5, 4 + day, hour);
        game
          ..invalidate(todayProvider)
          ..read(dayChangeProvider)();
        game.read(campaignControllerProvider).claimIdle();
        final recruit = game.read(recruitControllerProvider)
          ..draw(RecruitStand.premium, 1);
        while (recruit.draw(RecruitStand.premium, 10) != null) {}
        while (recruit.claimMilestone()) {}
        grow(
          keepsTeam:
              game.read(campaignProvider).normalCleared >= Stage.perChapter * 2,
        );
        if (!isBusy) visitTown();
        final isEarly =
            game.read(campaignProvider).normalCleared < Stage.perChapter * 2;
        grow(keepsTeam: !isEarly);
        pushStages();
        if (!isBusy) visitTown();
      }
      log.add(cleared());
      final low = game
          .read(squadProvider(LineupKind.campaign))
          .heroes
          .values
          .map((hero) => hero.owned.level)
          .reduce(min);
      states.add(
        '${day + 1}:${game.read(campaignProvider).normalCleared}/$low',
      );
      for (final MapEntry(key: difficulty, value: ends)
          in chapterDays.entries) {
        final done = game.read(campaignProvider).clearedIn(difficulty);
        while (ends.length < done ~/ Stage.perChapter) {
          ends.add(day + 1);
        }
      }
    }
    final campaign = game.read(campaignProvider);
    final levels = game
        .read(squadProvider(LineupKind.campaign))
        .heroes
        .values
        .map((hero) => hero.owned.level)
        .toList();
    printOnFailure('$log');
    if (days > 14) {
      // ignore: avoid_print
      print(
        'may rủi $luck, ${isBusy ? 'bận' : 'chăm'}: '
        'ngày:ải Thường/cấp $states\n  ngày qua từng chương ${chapterDays.values.toList()}\n  '
        '${campaign.cleared}, cấp $levels, '
        '${game.read(walletProvider)}, tháp ${game.read(towerProvider)}',
      );
    }
    return log;
  }

  /// Số ngày liền dài nhất không qua thêm ải nào.
  int longestStop(List<int> log) {
    var longest = 0;
    var current = 0;
    for (var day = 1; day < log.length; day++) {
      current = log[day] == log[day - 1] ? current + 1 : 0;
      if (current > longest) longest = current;
    }
    return longest;
  }

  for (var luck = 1; luck <= 3; luck++) {
    test('chơi đều mỗi ngày thì không kẹt, may rủi $luck', () async {
      final log = await live(luck: luck, hours: const [8, 12, 18, 22]);
      expect(log.first, greaterThanOrEqualTo(10), reason: '$log');
      expect(
        longestStop(log),
        lessThanOrEqualTo(days > 30 ? 10 : 3),
        reason: '$log',
      );
    });

    test('chỉ vào hai lần, bỏ việc phụ vẫn tiến được, $luck', () async {
      final log = await live(luck: luck, hours: const [8, 21], isBusy: true);
      expect(log.first, greaterThanOrEqualTo(6), reason: '$log');
      expect(longestStop(log), lessThanOrEqualTo(4), reason: '$log');
    });
  }
}
