import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';
import '../../support/newcomer.dart';
import '../../support/town.dart';

/// Các hướng dẫn sau chương 2: tăng bậc, Lò Rèn, đổi đội, Cửa Hàng, độ khó.
void main() {
  setUpAll(loadGameFonts);
  const later = ['stars', 'forge', 'squad', 'shop', 'hard', 'nightmare'];

  for (final (name, skips) in [('theo ngón tay', false), ('Bỏ qua', true)]) {
    testWidgets('chỉ đủ các mục sau chương 2, $name', (tester) async {
      rootBundle.clear();
      final overrides = (await tester.runAsync(testOverrides))!;
      setScreen(tester, const Size(390, 844));
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const TamQuocApp()),
      );
      final player = Newcomer(tester);
      final game = player.game;
      clearStages(game, 150);
      final star = game.read(rosterHeroesProvider).first.id;
      game.read(gameSaveProvider.notifier).commit((draft) {
        draft
          ..write(
            walletSlice,
            ResourceBag({
              for (final resource in GameResource.values) resource: 50000,
            }),
          )
          ..update(rosterSlice, (roster) => roster.recruit([star]))
          ..update(bagSlice, (bag) => bag.addItem(ItemKind.blueprint, 9))
          ..update(
            campaignSlice,
            (progress) => progress.copyWith(
              cleared: {...progress.cleared, Difficulty.hard: 150},
            ),
          )
          ..update(
            tutorialSlice,
            (progress) => progress.copyWith(
              finished: {...progress.finished}..removeAll(later),
            ),
          );
      });
      await tester.pump();
      await tester.tap(find.text(AppStrings.tapToStart));
      await player.wait(20);
      await player.play(
        skipsGuide: skips,
        maxSteps: 300,
        isDone: () => later.every(game.read(tutorialFactsProvider).isFinished),
      );
      // Chỉ tăng sao là làm thật; rèn thì chỉ cho xem, không tiêu bản vẽ.
      expect(game.read(rosterProvider)[star]!.stars, skips ? 1 : 2);
      expect(
        game.read(bagProvider).countOf(ItemKind.blueprint),
        greaterThanOrEqualTo(9),
      );
      if (!skips) {
        expect(
          player.spots,
          containsAll([
            'stars.go',
            'camp.forge',
            'forge.go',
            'formation.quick',
            'camp.shop',
            'shop.shelf',
            'map.difficulty',
            'chapters.1',
            'chapters.2',
          ]),
        );
      }
    });
  }
}
