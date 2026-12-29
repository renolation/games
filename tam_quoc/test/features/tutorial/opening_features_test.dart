import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/activity.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';
import '../../support/newcomer.dart';
import '../../support/town.dart';

/// Đã qua 2-15, các tính năng của thành và trại mở dồn một lượt.
void main() {
  setUpAll(loadGameFonts);

  for (final (name, skips, isAhead) in [
    ('theo ngón tay', false, false),
    ('bấm Bỏ qua', true, false),
    ('đã tự làm trước', false, true),
  ]) {
    testWidgets('mở lần lượt mọi tính năng, $name', (tester) async {
      rootBundle.clear();
      final overrides = (await tester.runAsync(testOverrides))!;
      setScreen(tester, const Size(390, 844));
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const TamQuocApp()),
      );
      final player = Newcomer(tester);
      const last = [
        'login',
        'quests',
        'camp',
        'dailyBoss',
        'tower',
        'puzzle',
        'arena',
        'pass',
        'codex',
        'dispatch',
      ];
      final game = player.game;
      clearStages(game, 30);
      game.read(gameSaveProvider.notifier).commit((draft) {
        if (isAhead) {
          for (final activity in [
            Activity.login,
            Activity.quest,
            Activity.build,
            Activity.dailyBoss,
            Activity.tower,
            Activity.puzzle,
            Activity.arena,
            Activity.pass,
            Activity.codex,
            Activity.dispatch,
          ]) {
            game.read(activityTrackerProvider)(draft, activity);
          }
        }
        draft
          ..write(
            walletSlice,
            ResourceBag({
              for (final resource in GameResource.values) resource: 50000,
            }),
          )
          ..update(
            tutorialSlice,
            (progress) => progress.copyWith(
              finished: {...progress.finished}..removeAll(last),
            ),
          );
      });
      await tester.pump();
      await tester.tap(find.text(AppStrings.tapToStart));
      await player.wait(20);
      await player.play(
        skipsGuide: skips,
        maxSteps: 400,
        isDone: () => last.every(game.read(tutorialFactsProvider).isFinished),
      );
      if (isAhead) expect(player.spots, isEmpty);
    });
  }
}
