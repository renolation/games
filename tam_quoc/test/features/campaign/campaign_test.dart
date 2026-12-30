import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/campaign_progress.dart';
import 'package:tam_quoc/features/campaign/domain/entities/milestone.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_controller.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryStore store;
  late ProviderContainer game;

  Future<ProviderContainer> open() async {
    rootBundle.clear();
    final container = ProviderContainer(
      overrides: await testOverrides(store: store),
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    store = MemoryStore();
    game = await open();
  });

  BattleReport fight(BattleMission mission, {int seed = 1}) => BattleEngine.run(
    allies: mission.ally.members,
    enemies: mission.enemy.members,
    seed: seed,
  );

  /// Đánh ải kế tiếp tới khi thắng, không quá [tries] trận.
  BattleReport? win({int tries = 20}) {
    for (var seed = 1; seed <= tries; seed++) {
      final mission = game.read(campaignControllerProvider).nextMission()!;
      final report = fight(mission, seed: seed);
      if (!report.isWin) continue;
      mission.settle(report);
      return report;
    }
    return null;
  }

  test('đội đầu game thắng được ải 1-1, nhận thưởng và mở ải kế', () async {
    final before = game.read(walletProvider);
    final stage = game.read(nextStageProvider)!;
    expect(stage.label, '1-1');
    expect(win(), isNotNull);
    expect(game.read(nextStageProvider)!.label, '1-2');
    expect(
      game.read(walletProvider)[GameResource.gold],
      before[GameResource.gold] + stage.reward.resources[GameResource.gold],
    );
    expect(game.read(profileProvider).exp, 100);

    final reopened = await open();
    expect(reopened.read(nextStageProvider)!.label, '1-2');
    expect(reopened.read(walletProvider), game.read(walletProvider));
  });

  test('ải đã qua không trả thưởng lần hai', () {
    final mission = game.read(campaignControllerProvider).nextMission()!;
    final report = win()!;
    final wallet = game.read(walletProvider);
    mission.settle(report);
    expect(game.read(walletProvider), wallet);
    expect(game.read(campaignProvider).normalCleared, 1);
  });

  test('thua thì không mất gì và được đánh lại', () {
    final heroes = game.read(heroesProvider);
    final mission = game.read(campaignControllerProvider).nextMission()!;
    final lost = BattleEngine.run(
      allies: mission.ally.members.take(1).toList(),
      enemies: game
          .read(campaignControllerProvider)
          .enemySide(
            game.read(campaignMapProvider).stage(Difficulty.normal, 90),
          )
          .members,
      seed: 1,
    );
    expect(heroes, isNotEmpty);
    expect(lost.isWin, isFalse);
    final wallet = game.read(walletProvider);
    final outcome = mission.settle(lost);
    expect(outcome.retry, isNotNull);
    expect(outcome.reward.resources.isEmpty, isTrue);
    expect(game.read(walletProvider), wallet);
    // Lời khuyên sau trận thua chỉ đúng khi chưa thắng lại.
    expect(game.read(campaignProvider).hasJustLost, isTrue);
    expect(win(), isNotNull);
    expect(game.read(campaignProvider).hasJustLost, isFalse);
  });

  test('chỉ bằng thưởng và lên cấp, đi được tới lúc mở Treo Máy', () {
    var guard = 0;
    while (game.read(campaignProvider).normalCleared < 5 && guard++ < 60) {
      for (final milestone in game.read(milestonesProvider)) {
        game.read(campaignControllerProvider).claimMilestone(milestone);
      }
      for (var i = 0; i < 100; i++) {
        final weakest = game.read(rosterHeroesProvider).last;
        final steps = game.read(heroesControllerProvider).levelUp(weakest.id);
        if (steps == 0) break;
      }
      win();
    }
    expect(game.read(campaignProvider).normalCleared, greaterThanOrEqualTo(5));
  });

  test('quà tiến độ nhận đúng một lần, chưa tới thì không nhận được', () {
    final first = game.read(milestonesProvider).first;
    final controller = game.read(campaignControllerProvider);
    expect(controller.claimMilestone(first), isFalse);
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            campaignSlice,
            (progress) =>
                progress.copyWith(cleared: {Difficulty.normal: first.stage}),
          ),
        );
    expect(game.read(hasMilestoneRewardProvider), isTrue);
    expect(controller.claimMilestone(first), isTrue);
    expect(controller.claimMilestone(first), isFalse);
    expect(
      game.read(campaignProvider).statusOf(first),
      MilestoneStatus.claimed,
    );
  });

  test('Khó mở theo từng chương của Thường', () {
    CampaignProgress at(int normal, [int hard = 0]) => CampaignProgress(
      cleared: {Difficulty.normal: normal, Difficulty.hard: hard},
    );
    expect(at(89).nextStage(Difficulty.hard), isNull);
    expect(at(90).nextStage(Difficulty.hard), 1);
    expect(at(90, 90).nextStage(Difficulty.hard), isNull);
    expect(at(105, 90).nextStage(Difficulty.hard), 91);
    expect(at(300, 149).nextStage(Difficulty.nightmare), isNull);
    expect(at(300, 150).nextStage(Difficulty.nightmare), 1);
    expect(at(300).nextStage(Difficulty.normal), isNull);
  });

  test('chương nào cũng mười lăm ải: 5 và 10 có tướng canh, 15 là trùm', () {
    final map = game.read(campaignMapProvider);
    expect(map.chapters.toSet(), hasLength(Stage.chapterCount));
    for (final difficulty in Difficulty.values) {
      final bosses = <String?>{};
      for (final stage in map.stages[difficulty]!) {
        final place = (stage.number - 1) % Stage.perChapter + 1;
        expect(stage.isBoss, place == 15, reason: stage.label);
        expect(Stage.isGuarded(stage.number), place == 5 || place == 10);
        expect(
          stage.reward.items.containsKey(ItemKind.gearChest),
          place % 5 == 0,
          reason: stage.label,
        );
        if (stage.isBoss) bosses.add(stage.bossId);
      }
      expect(bosses, hasLength(Stage.chapterCount));
    }
  });

  test('900 ải đều có tướng thật và đứng khác ô', () {
    final heroes = game.read(heroesProvider);
    final map = game.read(campaignMapProvider);
    for (final difficulty in Difficulty.values) {
      expect(map.stages[difficulty], hasLength(Stage.count));
      for (final stage in map.stages[difficulty]!) {
        final slots = {for (final enemy in stage.enemies) enemy.slot};
        expect(slots, hasLength(stage.enemies.length), reason: stage.label);
        for (final enemy in stage.enemies) {
          expect(heroes, contains(enemy.heroId), reason: stage.label);
        }
      }
    }
  });

  test('đội mạnh nhất chơi liền 900 ải, qua hết cả ba độ khó', () {
    const team = ['quan_vu', 'trieu_van', 'truong_phi', 'hoang_trung'];
    const last = 'gia_cat_luong';
    game.read(gameSaveProvider.notifier).commit((draft) {
      var armory = Armory.empty;
      final heroes = <String, OwnedHero>{};
      for (final id in [...team, last]) {
        final first = armory.nextId;
        armory = armory.add(['weapon_8', 'headgear_8', 'armor_8', 'boots_8']);
        for (var item = first; item < armory.nextId; item++) {
          for (var i = 0; i < GearItem.maxLevel; i++) {
            armory = armory.enhance(item);
          }
        }
        heroes[id] = OwnedHero(
          level: 180,
          stars: OwnedHero.maxStars,
          breakthrough: 16,
          gear: {
            for (final (index, slot) in GearSlot.values.indexed)
              slot: first + index,
          },
        );
      }
      draft
        ..write(armorySlice, armory)
        ..write(rosterSlice, Roster(heroes))
        ..write(
          lineupsSlice,
          const Lineups().withLineup(
            LineupKind.campaign,
            const Lineup().fill([
              for (final id in heroes.keys) game.read(heroesProvider)[id]!,
            ]),
          ),
        );
    });
    for (final difficulty in Difficulty.values) {
      game.read(campaignControllerProvider).selectDifficulty(difficulty);
      for (var number = 1; number <= Stage.count; number++) {
        final stage = game.read(nextStageProvider)!;
        expect((stage.difficulty, stage.number), (difficulty, number));
        expect(win(), isNotNull, reason: '$difficulty ${stage.label}');
      }
      expect(game.read(nextStageProvider), isNull);
      expect(game.read(campaignProvider).clearedIn(difficulty), Stage.count);
    }
  });
}
