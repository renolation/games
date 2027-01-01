import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/time/game_day.dart';
import 'package:tam_quoc/features/battle/presentation/game/battle_game.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';
import 'package:tam_quoc/features/welfare/welfare_di.dart';

import '../support/fakes.dart';
import '../support/town.dart';

/// Game đang mở mà sang ngày mới. Không đóng app, nên việc đầu ngày chạy giữa
/// lúc các màn đang hiện.
void main() {
  late DateTime now;
  late ProviderContainer game;

  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2026, 12, 31, 20);
    overrides = [
      ...await testOverrides(),
      clockProvider.overrideWithValue(() => now),
    ];
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const TamQuocApp()),
    );
    await tester.pump();
    game = ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));
    // Đủ xa để mọi tính năng theo ngày và theo tuần đều đã mở.
    clearStages(game, 60);
    await tester.tap(find.text(AppStrings.tapToStart));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  void expectFine(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(game.read(welfareProvider).onlineDay, game.read(todayProvider));
  }

  /// Tới 10 giây trước 0 giờ rồi để hẹn giờ của app tự báo sang ngày.
  Future<void> passMidnight(WidgetTester tester, DateTime day) async {
    now = day.subtract(const Duration(seconds: 10));
    game.invalidate(todayProvider);
    await tester.pump();
    await tester.pump();
    now = day;
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(game.read(todayProvider), GameDay.of(day));
    expectFine(tester);
  }

  for (final tab in [
    AppStrings.tabCity,
    AppStrings.tabCamp,
    AppStrings.tabBag,
    AppStrings.tabHeroes,
    AppStrings.tabCampaign,
  ]) {
    testWidgets('đang ở $tab thì sang năm, sang tuần, sang tháng', (
      tester,
    ) async {
      await start(tester);
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(game.read(hasMailProvider), isFalse);

      await passMidnight(tester, DateTime(2027));
      expect(game.read(canSignProvider), isTrue);
      // Chơi 4 giờ mà quên mở rương thì rương tới hòm thư.
      expect(game.read(hasMailProvider), isTrue);
      await passMidnight(tester, DateTime(2027, 1, 4));
      await passMidnight(tester, DateTime(2027, 2));
    });

    testWidgets('ẩn app ở $tab, hôm sau mở lại', (tester) async {
      await start(tester);
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      for (final day in [DateTime(2027, 1, 1, 9), DateTime(2027, 2, 1, 9)]) {
        now = now.add(const Duration(minutes: 30));
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        now = day;
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expectFine(tester);
      }
    });
  }

  for (final route in [
    AppRoutes.welfare,
    AppRoutes.login,
    AppRoutes.online,
    AppRoutes.quests,
    AppRoutes.videos,
    AppRoutes.mail,
    AppRoutes.shop,
    AppRoutes.recruit,
    AppRoutes.arena,
    AppRoutes.trials,
    AppRoutes.tower,
    AppRoutes.dailyBoss,
    AppRoutes.dispatch,
    AppRoutes.pass,
    AppRoutes.puzzles,
  ]) {
    testWidgets('đang mở $route thì sang ngày', (tester) async {
      await start(tester);
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pushNamed(route),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await passMidnight(tester, DateTime(2027));
      await passMidnight(tester, DateTime(2027, 2));
    });
  }

  testWidgets('đang đánh ải thì sang ngày', (tester) async {
    await start(tester);
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(
            AppRoutes.battle,
            arguments: game.read(campaignControllerProvider).nextMission(),
          ),
    );
    final battle = find.byType(GameWidget<BattleGame>);
    for (var i = 0; i < 60 && battle.evaluate().isEmpty; i++) {
      // Giải nén ảnh chạy ngoài đồng hồ giả của test.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(battle, findsOneWidget);
    await passMidnight(tester, DateTime(2027));
  });
}
