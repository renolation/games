import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_controller.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/inventory_controller.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';

/// Người mới làm đúng theo hướng dẫn thì không được thua những ải đầu.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// [luck] đổi may rủi khi rút và mở rương; [wearsGear] là người chơi tự mặc
  /// hết đồ có được.
  Future<void> play({required int luck, required bool wearsGear}) async {
    rootBundle.clear();
    final game = ProviderContainer(
      overrides: [
        ...await testOverrides(isNewcomer: true),
        randomProvider.overrideWithValue(GameRandom(luck)),
      ],
    );
    addTearDown(game.dispose);

    void setTeam(List<String> ids) {
      final heroes = game.read(heroesProvider);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              lineupsSlice,
              (lineups) => lineups.withLineup(
                LineupKind.campaign,
                const Lineup().fill([for (final id in ids) heroes[id]!]),
              ),
            ),
          );
    }

    void openChests() {
      expect(
        game
            .read(inventoryControllerProvider)
            .openChests(
              ItemKind.stageChest,
              game.read(bagProvider).countOf(ItemKind.stageChest),
            ),
        isNotNull,
      );
      if (!wearsGear) return;
      for (final id in game.read(rosterProvider).heroes.keys.toList()) {
        game.read(heroesControllerProvider).equipBest(id);
      }
    }

    void clearStage(double atLeast) {
      final mission = game.read(campaignControllerProvider).nextMission()!;
      var wins = 0;
      BattleReport? won;
      for (var seed = 1; seed <= 300; seed++) {
        final report = BattleEngine.run(
          allies: mission.ally.members,
          enemies: mission.enemy.members,
          seed: seed,
        );
        if (report.isWin) {
          wins++;
          won = report;
        }
      }
      expect(wins / 300, greaterThanOrEqualTo(atLeast), reason: mission.title);
      mission.settle(won!);
    }

    game.read(recruitControllerProvider).draw(RecruitStand.premium, 1);
    setTeam(['hoang_trung', 'tieu_kieu', 'truong_phi']);
    clearStage(1);
    game.read(heroesControllerProvider).levelUp('truong_phi');
    game.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(
        rosterSlice,
        (roster) => roster.recruit(['trieu_van', 'quach_gia']),
      );
    });
    setTeam([
      'hoang_trung',
      'tieu_kieu',
      'truong_phi',
      'trieu_van',
      'quach_gia',
    ]);
    clearStage(1);
    clearStage(1);
    final facts = game.read(tutorialFactsProvider) as SaveTutorialFacts;
    void trainTo(int level) {
      for (var i = 0; i < 100; i++) {
        final hero = facts.nextToTrain(level);
        if (hero != null) game.read(heroesControllerProvider).levelUp(hero.id);
      }
    }

    trainTo(6);
    expect(game.read(rosterProvider)['trieu_van']!.level, 6);
    clearStage(0.97);
    // Ải 1-4 rơi thanh kiếm đầu tiên.
    expect(game.read(heroesControllerProvider).equipBest('truong_phi'), 1);
    trainTo(9);
    clearStage(0.95);
    // Vừa mở treo máy thì kho có sẵn hai giờ.
    final idle = game.read(campaignControllerProvider).claimIdle()!;
    expect(idle.resources[GameResource.gold], greaterThanOrEqualTo(4200));
    // Từ đây làm đúng từng mục còn lại của kịch bản.
    final script = game.read(tutorialScriptProvider);
    final rest = script
        .skipWhile((section) => section.id != 'chests')
        .takeWhile((section) => section.id != 'camp');
    for (final section in rest) {
      game.read(gameSaveProvider.notifier).commit((draft) {
        draft.update(
          tutorialSlice,
          (progress) => progress.copyWith(
            finished: {
              for (final done in script.takeWhile((s) => s != section)) done.id,
            },
          ),
        );
      });
      // Giữa hai mục thì người chơi tự đánh bằng nút Ải Kế.
      while (!section.when.isMet(facts) &&
          game.read(campaignProvider).normalCleared < Stage.perChapter) {
        clearStage(0.9);
      }
      expect(section.when.isMet(facts), isTrue, reason: section.id);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => game
                .read(rewardGranterProvider)
                .grant(draft, section.startGift),
          );
      for (final step in section.steps) {
        if (step.spot == 'chest.open') openChests();
        if (step.trainTo case final level?) trainTo(level);
        if (step.spot == 'breakthrough.go') {
          final hero = facts.cappedHero!;
          expect(
            game.read(heroesControllerProvider).breakThrough(hero.id),
            isTrue,
          );
        }
        if (step.spot == 'map.drum') {
          // Trùm đầu tiên cố ý căng hơn: thua một lần rồi nâng cấp là qua.
          final next = game.read(campaignProvider).normalCleared + 1;
          clearStage(next == Stage.perChapter ? 0.75 : 0.95);
        }
      }
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) =>
                game.read(rewardGranterProvider).grant(draft, section.gift),
          );
    }
    expect(game.read(campaignProvider).normalCleared, 16);
  }

  for (var luck = 1; luck <= 5; luck++) {
    test('làm theo hướng dẫn thì tới được chương 2, may rủi $luck', () async {
      await play(luck: luck, wearsGear: luck.isEven);
    });
  }
}
