import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/camp/camp_di.dart';
import 'package:tam_quoc/features/camp/domain/entities/camp.dart';
import 'package:tam_quoc/features/dispatch/dispatch_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/domain/entities/bag.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_node.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_run.dart';
import 'package:tam_quoc/features/pass/pass_di.dart';

import '../support/fakes.dart';
import '../support/town.dart';

/// Mở hết các màn của Trú Địa và Thành Chính, lúc giàu và lúc trắng tay.
void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = [
      ...await testOverrides(),
      randomProvider.overrideWithValue(GameRandom(7)),
    ];
  });

  Future<ProviderContainer> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const TamQuocApp()),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> open(WidgetTester tester, String route, [Object? of]) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(route, arguments: of);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> goBack(WidgetTester tester) =>
      tap(tester, find.bySemanticsLabel(AppStrings.back).last);

  void setMoney(ProviderContainer game, int amount) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft
          ..write(
            walletSlice,
            ResourceBag({
              for (final resource in GameResource.values) resource: amount,
            }),
          )
          ..write(
            bagSlice,
            Bag(items: {if (amount > 0) ItemKind.blueprint: 999}),
          ),
      );

  for (final (name, size, padding) in const [
    ('iPhone 14', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
    ('Android nhỏ', Size(360, 640), EdgeInsets.only(top: 24)),
    ('Android dài', Size(412, 915), EdgeInsets.only(top: 32, bottom: 24)),
    ('tablet', Size(800, 1280), EdgeInsets.only(top: 24)),
  ]) {
    testWidgets('thành và trại không tràn chữ trên $name', (tester) async {
      setScreen(tester, size, padding: padding);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final game = await start(tester);
      clearStages(game, 60);

      for (final money in [99999999, 0]) {
        setMoney(game, money);
        await tester.pumpAndSettle();
        await tap(
          tester,
          find.bySemanticsLabel(RegExp('^${AppStrings.tabCamp}')).last,
        );
        for (final building in Building.values) {
          await open(tester, AppRoutes.building, building);
          await goBack(tester);
        }
        await open(tester, AppRoutes.forge);
        await tap(tester, find.text(AppStrings.forge).last);
        // Lượt trắng tay không rèn thêm được món nào.
        expect(game.read(armoryProvider).items, hasLength(1));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await goBack(tester);
        await open(tester, AppRoutes.shop);
        for (final label in AppStrings.shopTabs) {
          await tap(tester, find.text(label).last);
        }
        await goBack(tester);
        await open(tester, AppRoutes.quests);
        for (final label in AppStrings.questTabs) {
          await tap(tester, find.text(label).last);
        }
        await goBack(tester);
        for (final route in [
          AppRoutes.trials,
          AppRoutes.dailyBoss,
          AppRoutes.codex,
          AppRoutes.dispatch,
          AppRoutes.puzzles,
          AppRoutes.pass,
          AppRoutes.passShop,
          AppRoutes.tower,
          AppRoutes.arena,
          AppRoutes.mail,
          AppRoutes.welfare,
          AppRoutes.login,
          AppRoutes.online,
          AppRoutes.profile,
          AppRoutes.settings,
          AppRoutes.backup,
        ]) {
          await open(tester, route);
          await goBack(tester);
        }
      }
    });
  }

  testWidgets('cử tướng đi làm việc rồi nhận quà', (tester) async {
    setScreen(
      tester,
      const Size(360, 640),
      padding: const EdgeInsets.only(top: 24),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = await start(tester);
    clearStages(game, 23);
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            rosterSlice,
            (it) => it.recruit(game.read(heroesProvider).keys.toList()),
          ),
        );
    await tester.pumpAndSettle();
    await open(tester, AppRoutes.dispatch);
    for (final job in [...game.read(openJobsProvider)]) {
      await open(tester, AppRoutes.dispatchCrew, job.id);
      await tap(tester, find.text(AppStrings.quickPick));
      if (game.read(tripsProvider).length < 3) {
        await tap(tester, find.text(AppStrings.sendCrew).last);
      } else {
        await goBack(tester);
      }
    }
    expect(game.read(tripsProvider), hasLength(3));
    expect(find.textContaining('3/3'), findsOneWidget);
  });

  testWidgets('chuyện của 70 tướng và 24 duyên không tràn chữ', (tester) async {
    setScreen(
      tester,
      const Size(360, 640),
      padding: const EdgeInsets.only(top: 24),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = await start(tester);
    final heroes = game.read(heroesProvider).keys.toList();
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(rosterSlice, (it) => it.recruit(heroes)),
        );
    for (final id in heroes) {
      await open(tester, AppRoutes.codexHero, id);
      await goBack(tester);
    }
    await open(tester, AppRoutes.codex);
    await tap(tester, find.text(AppStrings.bonds));
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('các màn Vượt Quan không tràn chữ', (tester) async {
    setScreen(
      tester,
      const Size(360, 640),
      padding: const EdgeInsets.only(top: 24),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = await start(tester);
    clearStages(game, 60);
    await open(tester, AppRoutes.pass);
    await tap(tester, find.text(AppStrings.passStart));

    void change(PassRun Function(PassRun run) next) => game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            passSlice,
            (log) => log.withRun(next(game.read(passRunProvider)!)),
          ),
        );

    // Bùa có lời dài nhất ở từng lượt ba thẻ.
    final buffs = game.read(passRulesProvider).buffs.values.toList()
      ..sort((a, b) => b.textAt(3).length - a.textAt(3).length);
    for (var at = 0; at < buffs.length; at += 3) {
      final offer = [for (final it in buffs.skip(at).take(3)) it.id];
      change(
        (run) =>
            run.copyWith(offer: offer, buffs: {for (final id in offer) id: 2}),
      );
      await open(tester, AppRoutes.passBuff);
      await tap(tester, find.text(AppStrings.passTakeBuff));
    }

    // Đi hết ba quan, mở mọi chặng gặp được.
    final seen = <NodeKind>{};
    while (!game.read(passRunProvider)!.isOver) {
      final run = game.read(passRunProvider)!;
      final layer = game.read(passMapProvider)[run.path.length];
      for (final index in game.read(passChoicesProvider)) {
        final kind = layer[index].kind;
        seen.add(kind);
        if (kind == NodeKind.event || kind == NodeKind.merchant) {
          await open(tester, AppRoutes.passStop, index);
          await goBack(tester);
        }
      }
      game
          .read(passControllerProvider)
          .leave(
            run.steps % 2 == 0
                ? game.read(passChoicesProvider).last
                : game.read(passChoicesProvider).first,
          );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(seen, containsAll([NodeKind.event, NodeKind.merchant]));
    await tap(tester, find.text(AppStrings.passSeeEnd));
    expect(find.text(AppStrings.passAllDone), findsOneWidget);
    await tap(tester, find.text(AppStrings.done));
    await open(tester, AppRoutes.formation, LineupKind.pass);
    await goBack(tester);
  });

  testWidgets('bấm Nâng Cấp ở Luyện Binh Trường thì lên cấp', (tester) async {
    setScreen(tester, const Size(360, 640));
    final game = await start(tester);
    clearStages(game, 16);
    setMoney(game, 100000);
    await open(tester, AppRoutes.building, Building.barracks);
    await tap(tester, find.text(AppStrings.build));
    expect(game.read(campProvider).levelOf(Building.barracks), 2);
    // Hết trần thì có nút dẫn tới Đại Sảnh.
    await tap(tester, find.text(AppStrings.goToPlace('Đại Sảnh')));
    expect(find.text(AppStrings.levelUpTo(3)), findsOneWidget);
  });
}
