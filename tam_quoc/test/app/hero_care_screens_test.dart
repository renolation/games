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
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/domain/entities/bag.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

import '../support/fakes.dart';

/// Bấm hết các nút của túi đồ và các màn nuôi tướng, lúc đủ đồ và lúc trắng tay.
void main() {
  late List<Override> overrides;
  var seed = 1;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = [
      ...await testOverrides(),
      randomProvider.overrideWithValue(GameRandom(seed++)),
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

  Future<void> close(WidgetTester tester) =>
      tap(tester, find.bySemanticsLabel(AppStrings.close).last);

  Finder tab(String label) => find.bySemanticsLabel(RegExp('^$label')).last;

  for (final (name, size, padding) in const [
    ('iPhone 14', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
    ('Android nhỏ', Size(360, 640), EdgeInsets.only(top: 24)),
    ('Android dài', Size(412, 915), EdgeInsets.only(top: 32, bottom: 24)),
    ('tablet', Size(800, 1280), EdgeInsets.only(top: 24)),
  ]) {
    testWidgets('nuôi tướng không tràn chữ trên $name', (tester) async {
      setScreen(tester, size, padding: padding);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final game = await start(tester);
      game.read(gameSaveProvider.notifier).commit((draft) {
        draft
          ..write(
            walletSlice,
            ResourceBag({
              GameResource.gold: 999999999,
              GameResource.jade: 999999,
              GameResource.exp: 999999999,
              GameResource.breakthroughPill: 9999,
              GameResource.ember: 9999,
              GameResource.recruitOrder: 999,
            }),
          )
          ..write(
            bagSlice,
            Bag(
              items: {for (final kind in ItemKind.values) kind: 999},
              shards: const {'quan_vu': 45, 'trieu_van': 41, 'ma_sieu': 12},
            ),
          )
          ..update(
            armorySlice,
            (armory) =>
                armory.add(game.read(heroEconomyProvider).gearTypes.keys),
          )
          ..update(
            rosterSlice,
            (roster) => roster.recruit(['quach_gia', 'quach_gia']),
          );
      });
      await tester.pumpAndSettle();

      await tap(tester, tab(AppStrings.tabBag));
      for (final label in AppStrings.bagTabs) {
        await tap(tester, find.text(label).last);
      }
      await tap(tester, find.text(AppStrings.bagTabs[2]).last);
      await tap(tester, find.text(AppStrings.merge).first);
      expect(find.text('Quan Vũ về đội!'), findsOneWidget);
      await tap(tester, find.text(AppStrings.done));
      await tap(tester, find.text(AppStrings.merge).first);
      expect(find.textContaining('Triệu Vân trùng'), findsOneWidget);
      await tap(tester, find.text(AppStrings.done));

      await tap(tester, find.text(AppStrings.bagTabs[0]).last);
      for (final kind in ItemKind.values) {
        await tap(
          tester,
          find.bySemanticsLabel(RegExp('^${AppStrings.item(kind)}')).first,
        );
        if (find.text(AppStrings.use).evaluate().isEmpty) continue;
        await tap(tester, find.text(AppStrings.use));
        if (kind == ItemKind.ssrShard) {
          await tap(tester, find.text('Tào Tháo').last);
          expect(game.read(bagProvider).shardsOf('tao_thao'), 40);
          continue;
        }
        await tap(tester, find.text(AppStrings.useAll(999)));
        await tap(tester, find.text('+10'));
        await tap(tester, find.text(AppStrings.openChests(999)));
        await tap(tester, find.text(AppStrings.keep));
        expect(game.read(bagProvider).countOf(kind), 0);
      }

      await open(tester, AppRoutes.sellGear);
      await goBack(tester);

      const hero = 'quach_gia';
      OwnedHero owned() => game.read(rosterProvider).heroes[hero]!;
      await open(tester, AppRoutes.heroTraining, hero);
      while (owned().level < 20) {
        await tap(tester, find.text(AppStrings.levelFive));
      }
      await goBack(tester);
      await open(tester, AppRoutes.heroBreakthrough, hero);
      await tap(tester, find.text(AppStrings.goBreakthrough).last);
      expect(owned().breakthrough, 1);

      await open(tester, AppRoutes.heroStars, hero);
      await tap(tester, find.text(AppStrings.starProgress(2, 1)));
      expect(owned().stars, 2);
      while (find.text(AppStrings.done).evaluate().isNotEmpty) {
        await tap(tester, find.text(AppStrings.done).last);
      }
      await goBack(tester);

      await open(tester, AppRoutes.heroGear, hero);
      await tap(tester, find.text(AppStrings.wearBest));
      expect(owned().gear, hasLength(GearSlot.values.length));
      await tap(tester, find.text(AppStrings.swapGear));
      await close(tester);
      await tap(tester, find.text(AppStrings.enhance).last);
      expect(
        game.read(armoryProvider).items[owned().gear[GearSlot.weapon]]!.level,
        1,
      );
      await goBack(tester);

      final gearCount = game.read(armoryProvider).items.length;
      await open(tester, AppRoutes.sellGear);
      await tap(tester, find.text(AppStrings.pickAll));
      await tap(tester, find.text(AppStrings.sell).last);
      expect(game.read(armoryProvider).items.length, lessThan(gearCount));
      // Đồ đang mặc không bị bán.
      expect(
        owned().gear.values,
        everyElement(isIn(game.read(armoryProvider).items.keys)),
      );
    });
  }

  testWidgets('trắng tay thì các màn vẫn mở được, có chỗ chỉ đường', (
    tester,
  ) async {
    setScreen(tester, const Size(360, 640));
    final game = await start(tester);
    game.read(gameSaveProvider.notifier).commit((draft) {
      draft.write(walletSlice, ResourceBag({}));
    });
    await tester.pumpAndSettle();
    await tap(tester, tab(AppStrings.tabBag));
    for (final label in AppStrings.bagTabs) {
      await tap(tester, find.text(label).last);
      expect(find.text(AppStrings.bagEmpty), findsOneWidget);
    }
    await open(tester, AppRoutes.sellGear);
    await goBack(tester);
    for (final route in [
      AppRoutes.heroBreakthrough,
      AppRoutes.heroStars,
      AppRoutes.heroGear,
    ]) {
      await open(tester, route, 'truong_phi');
      await goBack(tester);
    }
  });
}
