import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sinh_ton_mini/app/app.dart';
import 'package:sinh_ton_mini/core/constants/app_strings.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';

import '../support/fakes.dart';

void main() {
  // Vòng lặp Flame luôn xin frame mới nên pumpAndSettle không bao giờ dừng.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  late FakeAdService ads;
  late FakeAudio audio;
  setUp(() {
    ads = FakeAdService();
    audio = FakeAudio();
  });

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Map<String, Object> stored = const {},
  }) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(ads: ads, audio: audio, stored: stored),
        child: const SurvivalApp(),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> pause(WidgetTester tester) async {
    await tester.tap(find.byTooltip(AppStrings.pauseTooltip));
    await settle(tester);
  }

  /// Xem hết quảng cáo có thưởng đang mở rồi đóng lại.
  Future<void> watchAd(WidgetTester tester, String button) async {
    await tap(tester, button);
    expect(ads.status.isShowing, isTrue);
    ads.earn();
    await settle(tester);
    ads.close();
    await settle(tester);
  }

  List<Text> upgradeTitles(WidgetTester tester) => [
    for (final title in const [
      AppStrings.upgradeDamage,
      AppStrings.upgradeFireRate,
      AppStrings.upgradeMoveSpeed,
      AppStrings.upgradeMaxHp,
      AppStrings.upgradeExtraBullet,
      AppStrings.upgradeMagnet,
    ])
      ...tester.widgetList<Text>(find.text(title)),
  ];

  SurvivalGame game(WidgetTester tester) => tester
      .widget<GameWidget<SurvivalGame>>(
        find.byWidgetPredicate((w) => w is GameWidget<SurvivalGame>),
      )
      .game!;

  testWidgets('settings opened from pause returns to the same run', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    final before = game(tester);
    expect(before.paused, isFalse);

    await pause(tester);
    expect(before.paused, isTrue);
    await tap(tester, AppStrings.settings);
    expect(find.text(AppStrings.settingsTitle), findsOneWidget);
    await tap(tester, AppStrings.music(true));
    expect(find.text(AppStrings.music(false)), findsOneWidget);
    await tap(tester, AppStrings.back);

    expect(find.text(AppStrings.paused), findsOneWidget);
    expect(game(tester), same(before));
    expect(before.paused, isTrue);
    await tap(tester, AppStrings.resume);
    expect(before.paused, isFalse);
  });

  testWidgets('level up offers a reroll once, then resumes', (tester) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await tap(tester, '[Lên cấp]');
    expect(game(tester).paused, isTrue);
    final before = upgradeTitles(tester).map((text) => text.data).toSet();
    expect(before, hasLength(3));
    await watchAd(tester, AppStrings.watchToReroll);
    // Đóng quảng cáo xong vẫn đang chọn nâng cấp, nên game vẫn dừng.
    expect(game(tester).paused, isTrue);
    final after = upgradeTitles(tester).map((text) => text.data).toSet();
    expect(after.intersection(before), isEmpty);
    expect(find.text(AppStrings.watchToReroll), findsNothing);
    await tap(tester, after.first!);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('defeat, revive, defeat, result, replay, home', (tester) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.watchToRevive);
    expect(audio.isMusicPlaying, isFalse);
    ads.earn();
    await settle(tester);
    // Đã được thưởng nhưng quảng cáo còn che màn hình.
    expect(game(tester).paused, isTrue);
    ads.close();
    await settle(tester);
    expect(game(tester).paused, isFalse);
    expect(audio.isMusicPlaying, isTrue);
    final container = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    );
    container.read(runProvider.notifier).updateClock(60);
    await tap(tester, '[Gục ngã]');
    expect(find.text(AppStrings.finished), findsOneWidget);
    await watchAd(tester, AppStrings.watchToDoubleCoins);
    expect(find.text(AppStrings.watchToDoubleCoins), findsNothing);
    await tap(tester, AppStrings.playAgain);
    expect(game(tester).paused, isFalse);
    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.home);
    expect(find.text(AppStrings.play), findsOneWidget);
  });

  testWidgets('abandoning goes to the result; a new run starts fresh', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await pause(tester);
    await tap(tester, AppStrings.abandonRun);
    expect(find.text(AppStrings.finished), findsOneWidget);
    await tap(tester, AppStrings.home);
    await tap(tester, AppStrings.play);
    expect(find.byTooltip(AppStrings.pauseTooltip), findsOneWidget);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('system back pauses instead of leaving the run', (tester) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text(AppStrings.paused), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byTooltip(AppStrings.pauseTooltip), findsOneWidget);
  });

  testWidgets('the joystick moves the player until released or paused', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    final player = game(tester).player;
    final stick = game(tester).joystick.absoluteCenter.toOffset();
    final origin = player.position.clone();

    final gesture = await tester.startGesture(stick);
    // Kéo quá mép cần: tốc độ vẫn không vượt mức tối đa.
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(20, 0));
    }
    await tester.pump();
    final from = player.position.x;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(player.position.x - from, closeTo(Balance.playerSpeed, 1));
    expect(player.position.y, origin.y);

    // Tạm dừng khi ngón tay còn giữ cần, rồi thả ra trong lúc dừng.
    final container = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    );
    container.read(runProvider.notifier).pause();
    await settle(tester);
    final paused = player.position.clone();
    await settle(tester);
    expect(player.position, paused);
    await gesture.up();
    await tap(tester, AppStrings.resume);
    expect(player.position, paused);

    await pause(tester);
    await tap(tester, AppStrings.abandonRun);
    await tap(tester, AppStrings.playAgain);
    expect(player.position, origin);
  });

  testWidgets('going to the background freezes a run and a pause stays', (
    tester,
  ) async {
    void lifecycle(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    void background() {
      lifecycle(AppLifecycleState.inactive);
      lifecycle(AppLifecycleState.hidden);
      lifecycle(AppLifecycleState.paused);
    }

    void foreground() {
      lifecycle(AppLifecycleState.hidden);
      lifecycle(AppLifecycleState.inactive);
      lifecycle(AppLifecycleState.resumed);
    }

    await start(tester);
    await tap(tester, AppStrings.play);
    background();
    expect(game(tester).paused, isTrue);
    foreground();
    await settle(tester);
    expect(game(tester).paused, isFalse);

    await pause(tester);
    background();
    foreground();
    await settle(tester);
    expect(game(tester).paused, isTrue);
  });

  // Tràn layout làm test hỏng, nên chỉ cần đi qua mọi màn trên máy nhỏ.
  testWidgets('every screen fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, size: const Size(320, 568));
    await tap(tester, AppStrings.settings);
    await tap(tester, AppStrings.back);
    await tap(tester, AppStrings.play);
    await tap(tester, '[Lên cấp]');
    await tap(tester, upgradeTitles(tester).first.data!);
    await pause(tester);
    await tap(tester, AppStrings.resume);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.declineRevive);
    expect(find.text(AppStrings.finished), findsOneWidget);
  });

  testWidgets('video buttons are hidden until an ad is loaded', (tester) async {
    ads.status = ads.status.copyWith(rewardedReady: false);
    await start(tester);
    await tap(tester, AppStrings.play);
    await tap(tester, '[Gục ngã]');
    expect(find.text(AppStrings.watchToRevive), findsNothing);
    ads.status = ads.status.copyWith(rewardedReady: true);
    await settle(tester);
    expect(find.text(AppStrings.watchToRevive), findsOneWidget);
  });

  testWidgets('closing a rewarded ad early leaves the choice open', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.watchToRevive);
    ads.close();
    await settle(tester);
    expect(find.text(AppStrings.watchToRevive), findsOneWidget);
    expect(game(tester).paused, isTrue);
  });

  testWidgets('leaving the third result waits for the interstitial', (
    tester,
  ) async {
    await start(tester, stored: {'progress.completed_runs': 1});
    await tap(tester, AppStrings.play);
    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.playAgain);
    expect(ads.interstitialsShown, 0);

    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.playAgain);
    expect(ads.interstitialsShown, 1);
    expect(find.text(AppStrings.finished), findsOneWidget);
    expect(game(tester).paused, isTrue);
    ads.close();
    await settle(tester);
    expect(find.text(AppStrings.finished), findsNothing);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('home shows the banner and sells upgrades', (tester) async {
    await start(tester, stored: {'progress.coins': 60});
    expect(find.text('banner'), findsOneWidget);
    await tap(tester, AppStrings.permanentHp);
    await tap(tester, AppStrings.permanentHp);
    await tap(tester, AppStrings.play);
    expect(find.text('banner'), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    );
    expect(container.read(runProvider).maxHp, 110);
  });
}
