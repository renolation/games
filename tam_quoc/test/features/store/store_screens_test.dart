import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/constants/store_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/activity.dart';
import 'package:tam_quoc/core/widgets/game_button.dart';
import 'package:tam_quoc/core/widgets/game_tab_bar.dart';
import 'package:tam_quoc/core/widgets/home_tab_bar.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/store/domain/entities/store_catalog.dart';
import 'package:tam_quoc/features/store/domain/entities/store_mode.dart';
import 'package:tam_quoc/features/store/presentation/widgets/purchase_flow.dart';
import 'package:tam_quoc/features/store/store_controller.dart';
import 'package:tam_quoc/features/store/store_di.dart';

import '../../support/fakes.dart';

void main() {
  late List<Override> base;

  setUpAll(loadGameFonts);
  setUp(() async {
    rootBundle.clear();
    base = await testOverrides();
  });

  Future<ProviderContainer> start(
    WidgetTester tester, {
    StoreMode mode = StoreMode.test,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...base, storeModeProvider.overrideWithValue(mode)],
        child: const TamQuocApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));
  }

  Future<void> open(WidgetTester tester, String route, [Object? of]) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(route, arguments: of);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$route $of');
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  void clearTo(ProviderContainer game, int stage) =>
      game.read(gameSaveProvider.notifier).commit((draft) {
        for (var n = 1; n <= stage; n++) {
          draft.update(
            campaignSlice,
            (it) => it.clear(
              game.read(campaignMapProvider).stage(Difficulty.normal, n),
            ),
          );
          game.read(activityTrackerProvider)(draft, Activity.stageCleared);
        }
      });

  /// Mở hết các màn của cửa hàng; test nền báo lỗi nếu có chỗ tràn.
  Future<void> openAll(WidgetTester tester) async {
    for (final tab in StoreTab.values) {
      await open(tester, AppRoutes.store, tab);
    }
    for (final route in [
      AppRoutes.firstPay,
      AppRoutes.totalPay,
      AppRoutes.storeLimit,
      AppRoutes.settings,
      AppRoutes.guide,
    ]) {
      await open(tester, route);
    }
  }

  testWidgets('cửa hàng tắt thì không có lối vào nào', (tester) async {
    final game = await start(tester, mode: StoreMode.off);
    game.read(homeTabProvider.notifier).open(GameTab.city);
    await tester.pumpAndSettle();
    expect(find.text(StoreStrings.store), findsNothing);
    expect(find.text(StoreStrings.firstPay), findsNothing);
    await open(tester, AppRoutes.settings);
    expect(find.text(StoreStrings.eraseTests), findsNothing);
    expect(find.text(StoreStrings.restore), findsNothing);
  });

  testWidgets('mọi màn không tràn khi chưa mua gì', (tester) async {
    await start(tester);
    await openAll(tester);
  });

  testWidgets('mọi màn không tràn khi đã mua hết và lên VIP 10', (
    tester,
  ) async {
    final game = await start(tester);
    final control = game.read(storeControllerProvider)
      ..saveLimits(monthlyLimit: null, birthYear: 1990);
    clearTo(game, 300);
    for (final product in game.read(storeCatalogProvider).products.values) {
      await control.buy(product.id);
    }
    for (var i = 0; i < 20; i++) {
      await control.buy('jade_999');
    }
    expect(game.read(storeRightsProvider).vipLevel, 10);
    await tester.pumpAndSettle();
    await openAll(tester);
  });

  testWidgets('mỗi gói: xác nhận ghi rõ mua thử, rồi nhận quà', (tester) async {
    final game = await start(tester);
    game
        .read(storeControllerProvider)
        .saveLimits(monthlyLimit: null, birthYear: 1990);
    clearTo(game, 300);
    final catalog = game.read(storeCatalogProvider);
    for (final kind in ProductKind.values) {
      final product = catalog.of(kind).first;
      // Mua ở đúng thẻ có gói này.
      final tab = switch (kind) {
        ProductKind.jade => StoreTab.jade,
        ProductKind.monthCard || ProductKind.lifeCard => StoreTab.cards,
        ProductKind.fund => StoreTab.fund,
        ProductKind.pass => StoreTab.pass,
        _ => StoreTab.packs,
      };
      await open(tester, AppRoutes.store, tab);
      buyProduct(
        tester.element(find.text(StoreStrings.tabs[tab.index]).last),
        _RefProbe.of(tester),
        product,
      ).ignore();
      await tester.pumpAndSettle();
      expect(find.text(StoreStrings.confirmTitle), findsOneWidget);
      expect(find.text(StoreStrings.testNote).last, findsOneWidget);
      await tap(tester, find.text(StoreStrings.payTest));
      expect(
        find.text(StoreStrings.doneTitle),
        findsOneWidget,
        reason: '$kind',
      );
      await tap(tester, find.text(StoreStrings.ok));
      expect(game.read(storeBookProvider).purchases.last.productId, product.id);
    }
  });

  testWidgets('gói ngọc kèm thu nhập: nói rõ trước khi mua, nhận mỗi ngày', (
    tester,
  ) async {
    final game = await start(tester);
    game
        .read(storeControllerProvider)
        .saveLimits(monthlyLimit: null, birthYear: 1990);
    await open(tester, AppRoutes.store, StoreTab.jade);
    final rules = [
      StoreStrings.incomeLine(3, 30),
      StoreStrings.incomeAgain,
      StoreStrings.incomeBoth(6, StoreStrings.jade(3400)),
    ];
    for (final rule in rules) {
      expect(find.text('•  $rule'), findsOneWidget);
    }
    expect(find.text(StoreStrings.claimDays(1)), findsNothing);
    await tap(tester, find.widgetWithText(GameButton, '249.000đ'));
    for (final rule in rules) {
      expect(find.text(rule), findsOneWidget);
    }
    expect(find.text(StoreStrings.incomeNote), findsNWidgets(2));
    await tap(tester, find.text(StoreStrings.payTest));
    await tap(tester, find.text(StoreStrings.ok));
    expect(find.text(StoreStrings.daysLeft(30)), findsOneWidget);
    expect(game.read(storeNewsProvider), contains(StoreTab.jade));
    await tap(tester, find.text(StoreStrings.claimDays(1)));
    await tap(tester, find.widgetWithText(GameButton, AppStrings.done));
    expect(find.text(StoreStrings.claimedToday), findsOneWidget);
    expect(game.read(storeNewsProvider), isNot(contains(StoreTab.jade)));
  });

  testWidgets('chọn tướng VIP hỏi lại trước khi mất lượt', (tester) async {
    final game = await start(tester);
    final control = game.read(storeControllerProvider)
      ..saveLimits(monthlyLimit: null, birthYear: 1990);
    for (var i = 0; i < 21; i++) {
      await control.buy('jade_999');
    }
    await open(tester, AppRoutes.store, StoreTab.vip);
    for (final (button, name) in [
      (StoreStrings.chooseSr, 'Lục Tốn'),
      (StoreStrings.chooseSsr, 'Tư Mã Ý'),
    ]) {
      await tap(tester, find.text(button));
      await tap(tester, find.text(name));
      await tap(tester, find.text(StoreStrings.chooseAgain));
      final rights = game.read(storeRightsProvider);
      expect(rights.canChooseSsr, isTrue);
      expect(rights.canChooseSr, button == StoreStrings.chooseSr);
      await tap(tester, find.text(name));
      await tap(tester, find.text(StoreStrings.chooseYes));
      await tap(tester, find.widgetWithText(GameButton, AppStrings.done));
    }
    final roster = game.read(rosterProvider);
    expect(roster.owns('luc_ton') && roster.owns('tu_ma_y'), isTrue);
    expect(find.text(StoreStrings.chooseSr), findsNothing);
    expect(find.text(StoreStrings.chooseSsr), findsNothing);
  });

  testWidgets('hủy, mất mạng, kiểm tra lại', (tester) async {
    final game = await start(tester);
    await open(tester, AppRoutes.store);
    final pack = find.bySemanticsLabel(RegExp('600 ngọc|300 ngọc')).first;
    await tap(tester, pack);
    await tap(tester, find.text(StoreStrings.cancel));
    expect(game.read(storeBookProvider).purchases, isEmpty);

    await tap(tester, pack);
    await tap(tester, find.text(StoreStrings.tryOffline));
    expect(find.text(StoreStrings.failTitle), findsOneWidget);
    await tap(tester, find.text(StoreStrings.recheck));
    expect(find.text(StoreStrings.doneTitle), findsOneWidget);
    await tap(tester, find.text(StoreStrings.toFirstPay));
    expect(find.text(StoreStrings.reached), findsOneWidget);
    await tap(tester, find.text(StoreStrings.claim).first);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text(StoreStrings.claimed), findsWidgets);
  });

  testWidgets('Chiến Lệnh sát cuối mùa thì báo còn kịp tới cấp nào', (
    tester,
  ) async {
    final game = await start(tester);
    final rights = game.read(storeRightsProvider);
    await open(tester, AppRoutes.store, StoreTab.pass);
    await tap(
      tester,
      find.text(StoreStrings.openFor(StoreStrings.price(99000))),
    );
    expect(
      find.text(StoreStrings.passLate(rights.seasonDaysLeft, rights.passReach)),
      rights.isPassLate ? findsOneWidget : findsNothing,
    );
  });

  testWidgets('dưới 18 tuổi chạm mức thì được dẫn tới giới hạn', (
    tester,
  ) async {
    final game = await start(tester);
    final control = game.read(storeControllerProvider);
    await control.buy('jade_99');
    await control.buy('jade_99');
    await open(tester, AppRoutes.store);
    await tap(tester, find.bySemanticsLabel(RegExp('^300 ngọc')).first);
    expect(find.text(StoreStrings.confirmTitle), findsNothing);
    expect(find.text(StoreStrings.unknownAge('200.000đ')), findsOneWidget);
    await tap(tester, find.text(StoreStrings.declareAge));
    expect(find.text(StoreStrings.birthYear), findsOneWidget);
    await tap(tester, find.text(StoreStrings.save));
    expect(game.read(storeRightsProvider).monthlyLimit, 200000);

    // Đã khai tuổi thì lời báo nói đã chi bao nhiêu.
    await open(tester, AppRoutes.store);
    await tap(tester, find.bySemanticsLabel(RegExp('^300 ngọc')).first);
    expect(
      find.text(StoreStrings.overLimit('200.000đ', '198.000đ')),
      findsOneWidget,
    );
    expect(find.text(StoreStrings.changeLimit), findsOneWidget);
  });

  testWidgets('mời gói phá ải ở Thành Chính, một lần mỗi ngày, không sau trận '
      'thua', (tester) async {
    final game = await start(tester);
    clearTo(game, 30);
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => game.read(activityTrackerProvider)(draft, Activity.defeat),
        );
    game.read(homeTabProvider.notifier).open(GameTab.city);
    // Chờ các cửa sổ báo lên cấp qua hết.
    Future<void> look() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        if (find.text(StoreStrings.cleared(2)).evaluate().isNotEmpty) return;
        if (tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .canPop()) {
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pumpAndSettle();
        }
      }
    }

    await look();
    expect(find.text(StoreStrings.cleared(2)), findsNothing);

    game.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(
        campaignSlice,
        (it) => it.clear(
          game.read(campaignMapProvider).stage(Difficulty.normal, 31),
        ),
      );
      game.read(activityTrackerProvider)(draft, Activity.stageCleared);
    });
    await look();
    expect(find.text(StoreStrings.cleared(2)), findsOneWidget);
    // Nút bỏ qua to bằng nút mua.
    expect(
      tester.getSize(find.widgetWithText(GameButton, StoreStrings.later)),
      tester.getSize(find.widgetWithText(GameButton, '49.000đ')),
    );
    await tap(tester, find.text(StoreStrings.later));
    await look();
    expect(find.text(StoreStrings.cleared(2)), findsNothing);
  });
}

/// Lấy `WidgetRef` của app để gọi thẳng luồng mua.
abstract final class _RefProbe {
  static WidgetRef of(WidgetTester tester) =>
      tester.state<ConsumerState<TamQuocApp>>(find.byType(TamQuocApp)).ref;
}
