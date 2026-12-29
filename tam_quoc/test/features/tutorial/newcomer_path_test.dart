import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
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

  test('làm theo hướng dẫn thì không kẹt sáu ải đầu', () async {
    rootBundle.clear();
    final game = ProviderContainer(
      overrides: await testOverrides(isNewcomer: true),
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
    // Rương nhận từ các ải và kho treo máy.
    final bag = game.read(inventoryControllerProvider);
    for (final chest in [ItemKind.gearChest, ItemKind.stageChest]) {
      final reward = bag.openChests(
        chest,
        game.read(bagProvider).countOf(chest),
      );
      expect(reward, isNotNull);
    }
    for (final id in game.read(rosterProvider).heroes.keys.toList()) {
      game.read(heroesControllerProvider).equipBest(id);
    }
    trainTo(13);
    clearStage(0.95);
  });
}
