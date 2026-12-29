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
import 'package:tam_quoc/features/camp/camp_di.dart';
import 'package:tam_quoc/features/camp/domain/entities/camp.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/domain/entities/bag.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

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
