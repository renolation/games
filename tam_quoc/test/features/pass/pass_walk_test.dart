import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_node.dart';

import '../../support/fakes.dart';
import '../../support/newcomer.dart';
import '../../support/pass_walker.dart';
import '../../support/town.dart';

/// Bấm thật trên màn từ lúc lên đường tới lúc hết chuyến.
void main() {
  setUpAll(loadGameFonts);

  testWidgets('đi hết một chuyến, ghé đủ loại chặng', (tester) async {
    rootBundle.clear();
    setScreen(tester, const Size(390, 844));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...(await tester.runAsync(testOverrides))!,
          randomProvider.overrideWithValue(GameRandom(7)),
        ],
        child: const TamQuocApp(),
      ),
    );
    final player = Newcomer(tester);
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await player.wait();
    clearStages(player.game, 60);
    player.game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            rosterSlice,
            (_) => Roster({
              for (final id in [
                'trieu_van',
                'quach_gia',
                'truong_phi',
                'hoang_trung',
                'tieu_kieu',
                'quan_vu',
                'chu_du',
              ])
                id: const OwnedHero(level: 40, breakthrough: 3),
            }),
          ),
        );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(AppRoutes.pass);
    await player.wait();
    await tester.tap(find.text(AppStrings.passStart));
    await player.wait();
    expect(
      await walkPass(player),
      containsAll([NodeKind.rest, NodeKind.merchant, NodeKind.event]),
    );
  });
}
