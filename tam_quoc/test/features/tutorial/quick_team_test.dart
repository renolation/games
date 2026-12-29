import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/battle/domain/services/team_picker.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

/// Người mới rút mười rồi bấm Ra Trận Nhanh: rút trúng ai thì đội cũng phải
/// qua được các ải đầu khi nâng cấp theo hướng dẫn, kể cả chưa mặc đồ.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Số ải đã qua và cấp mà hướng dẫn cho nâng tới trước ải kế.
  const levels = {3: 6, 4: 9, 5: 13, 6: 15, 7: 17, 8: 19};

  for (var luck = 1; luck <= 12; luck++) {
    test('Ra Trận Nhanh xếp được đội biết đánh, may rủi $luck', () async {
      rootBundle.clear();
      final game = ProviderContainer(
        overrides: [
          ...await testOverrides(isNewcomer: true),
          randomProvider.overrideWithValue(GameRandom(luck)),
        ],
      );
      addTearDown(game.dispose);
      final recruit = game.read(recruitControllerProvider)
        ..draw(RecruitStand.premium, 1);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.write(
              walletSlice,
              ResourceBag({GameResource.recruitOrder: 10}),
            ),
          );
      expect(recruit.draw(RecruitStand.premium, 10), isNotNull);
      clearStages(game, 1);

      final heroes = {
        for (final hero in game.read(rosterHeroesProvider)) hero.id: hero,
      };
      final lineup = TeamPicker(
        shape: const Lineup().shape,
        memberAt: (hero, slot) => heroes[hero.id]!.memberAt(slot),
        rivals: game.read(upcomingRivalsProvider),
      ).pick([for (final hero in heroes.values) hero.profile]);
      expect(lineup.isFull, isTrue);

      for (final MapEntry(key: cleared, value: level) in levels.entries) {
        game.read(gameSaveProvider.notifier).commit((draft) {
          draft
            ..update(
              lineupsSlice,
              (lineups) => lineups.withLineup(LineupKind.campaign, lineup),
            )
            ..update(rosterSlice, (roster) {
              var next = roster;
              for (final id in lineup.slots.values) {
                next = next.update(id, (hero) => hero.copyWith(level: level));
              }
              return next;
            });
        });
        clearStages(game, cleared);
        final mission = game.read(campaignControllerProvider).nextMission()!;
        final wins = [
          for (var seed = 1; seed <= 100; seed++)
            BattleEngine.run(
              allies: mission.ally.members,
              enemies: mission.enemy.members,
              seed: seed,
            ),
        ].where((report) => report.isWin).length;
        expect(
          wins,
          greaterThanOrEqualTo(60),
          reason: '${mission.title}: ${lineup.slots.values}',
        );
      }
    });
  }
}
