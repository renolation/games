import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sinh_ton_mini/app/app.dart';
import 'package:sinh_ton_mini/core/constants/app_strings.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/level_up_overlay.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/shop/offer_card.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/widgets/shop/shop_overlay.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';
import 'package:sinh_ton_mini/features/progression/progression_di.dart';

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
  setUpAll(preloadGameImages);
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

  /// Từ Trang chủ qua hai màn chọn vào thẳng đợt 1.
  Future<void> play(WidgetTester tester) async {
    await tap(tester, AppStrings.play);
    await tap(tester, AppStrings.nextPickCharacter);
    await tap(tester, AppStrings.nextPickWeapon);
    await tap(tester, AppStrings.enterWave(1));
  }

  Future<void> pause(WidgetTester tester) async {
    await tester.tap(find.byTooltip(AppStrings.pauseTooltip));
    await settle(tester);
  }

  /// Rời màn "Qua màn": bấm Chọn nâng cấp nếu còn lượt, không thì Vào cửa hàng.
  Future<void> passClear(WidgetTester tester) async {
    final hasUpgrade = find
        .text(AppStrings.chooseUpgradeCta)
        .evaluate()
        .isNotEmpty;
    await tap(
      tester,
      hasUpgrade ? AppStrings.chooseUpgradeCta : AppStrings.enterShopCta,
    );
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

  List<String> cardTitles(WidgetTester tester) => [
    for (final card in ProviderScope.containerOf(
      tester.element(find.byType(LevelUpOverlay)),
    ).read(runProvider).cards)
      AppStrings.statName(card.stat.name),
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
    await play(tester);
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

  testWidgets('level up rerolls twice in a row, then the next wave starts', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Lên cấp]');
    await tap(tester, '[Xong đợt]');
    expect(game(tester).paused, isTrue);
    await passClear(tester);
    for (var count = 1; count <= 2; count++) {
      await watchAd(tester, AppStrings.watchToReroll);
      // Đóng quảng cáo xong vẫn đang chọn nâng cấp, nên game vẫn dừng.
      expect(game(tester).paused, isTrue);
      expect(find.text(AppStrings.rerollsWatched(count)), findsOneWidget);
    }
    await tap(tester, AppStrings.upgradeOddsLink);
    expect(find.text('60%'), findsOneWidget);
    await tap(tester, AppStrings.understood);
    await tap(tester, cardTitles(tester).first);
    expect(find.text(AppStrings.shopTitle), findsOneWidget);
    expect(game(tester).paused, isTrue);
    await tap(tester, AppStrings.enterWave(2));
    expect(game(tester).paused, isFalse);
    expect(find.text(AppStrings.waveOf(2, 10)), findsOneWidget);
  });

  testWidgets('the shop buys, holds, rerolls and explains refusals', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Xong đợt]');
    await passClear(tester);
    RunState run() =>
        ProviderScope.containerOf(tester.element(find.byType(ShopOverlay)))
            .read(runProvider);

    final price = AppStrings.gems(run().shop!.offers.first!.price);
    expect(find.byType(OfferCard), findsNWidgets(4));
    await tester.tap(find.text(price).first);
    await settle(tester);
    expect(
      find.text(AppStrings.cannotAfford(Balance.videoGems)),
      findsOneWidget,
    );

    // Hai video nhận ngọc liên tiếp rồi mua. Vào cửa hàng đã có 10 ngọc
    // thưởng qua màn.
    await watchAd(tester, AppStrings.gainGems(Balance.videoGems));
    await watchAd(tester, AppStrings.gainGems(Balance.videoGems));
    expect(run().wallet.gems, Balance.levelClearGems + Balance.videoGems * 2);
    await tester.tap(find.text(price).first);
    await settle(tester);
    expect(find.text(AppStrings.bought), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.hold).first);
    await settle(tester);
    expect(find.text(AppStrings.held), findsOneWidget);
    await watchAd(tester, AppStrings.freeReroll);
    await watchAd(tester, AppStrings.freeReroll);
    expect(find.text(AppStrings.rerolledFree), findsOneWidget);
    expect(run().shop!.offers.where((offer) => offer!.isHeld), hasLength(1));

    // Giữ cả 4 món thì không mời xem video đổi hàng nữa.
    while (find.byTooltip(AppStrings.hold).evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip(AppStrings.hold).first);
      await settle(tester);
    }
    expect(find.text(AppStrings.freeReroll), findsNothing);
    await tap(tester, AppStrings.reroll);
    expect(find.text(AppStrings.allHeld), findsOneWidget);

    await tap(tester, AppStrings.oddsLink);
    expect(find.text('58%'), findsOneWidget);
    await tap(tester, AppStrings.understood);
    await tap(tester, AppStrings.statsLink);
    expect(find.text('Máu tối đa'), findsOneWidget);
    await tap(tester, AppStrings.backToShop);
    await tap(tester, AppStrings.enterWave(2));
    expect(game(tester).paused, isFalse);
  });

  testWidgets('defeat, revive, defeat, result, replay, home', (tester) async {
    await start(tester);
    await play(tester);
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
    // Hồi sinh lần hai trong cùng một ván.
    await tap(tester, '[Gục ngã]');
    await watchAd(tester, AppStrings.watchToRevive);
    expect(game(tester).paused, isFalse);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.declineRevive);
    expect(find.text(AppStrings.diedTitle), findsOneWidget);
    await tap(tester, AppStrings.playAgain);
    expect(find.text(AppStrings.charactersTitle), findsOneWidget);
    await tap(tester, AppStrings.nextPickWeapon);
    await tap(tester, AppStrings.enterWave(1));
    expect(game(tester).paused, isFalse);
    expect(find.text(AppStrings.waveOf(1, 10)), findsOneWidget);
    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.home);
    expect(find.text(AppStrings.play), findsOneWidget);
  });

  testWidgets('abandoning goes to the result; a new run starts fresh', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    await pause(tester);
    await tap(tester, AppStrings.abandonRun);
    expect(find.text(AppStrings.abandonedTitle), findsOneWidget);
    await tap(tester, AppStrings.home);
    await play(tester);
    expect(find.byTooltip(AppStrings.pauseTooltip), findsOneWidget);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('system back pauses instead of leaving the run', (tester) async {
    await start(tester);
    await play(tester);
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
    await play(tester);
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
  });

  void moveToBackground(WidgetTester tester) => const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  Future<void> returnToApp(WidgetTester tester) async {
    const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle(tester);
  }

  testWidgets('leaving the app during a wave comes back to a frozen pause', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    final fire = game(tester).enemyFire
      ..shoot(
        EnemyType.slime,
        Balance.enemies[EnemyType.slime]!.attack,
        damage: 6,
        from: Vector2(100, 100),
        target: Vector2(500, 100),
      );
    await tester.pump(const Duration(milliseconds: 100));
    moveToBackground(tester);
    expect(game(tester).paused, isTrue);
    final left = fire.projectiles.single.position.clone();
    await returnToApp(tester);
    expect(find.text(AppStrings.paused), findsOneWidget);
    expect(game(tester).paused, isTrue);
    expect(fire.projectiles.single.position, left);

    // Đang tạm dừng sẵn thì vẫn ở màn đó.
    moveToBackground(tester);
    await returnToApp(tester);
    expect(find.text(AppStrings.paused), findsOneWidget);
    await tap(tester, AppStrings.resume);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('leaving the app keeps every other screen of a run', (
    tester,
  ) async {
    Future<void> expectKept(String text) async {
      expect(find.text(text), findsOneWidget);
      moveToBackground(tester);
      await returnToApp(tester);
      expect(find.text(text), findsOneWidget);
      expect(find.text(AppStrings.paused), findsNothing);
      expect(game(tester).paused, isTrue);
    }

    await start(tester);
    await play(tester);
    await tap(tester, '[Lên cấp]');
    await tap(tester, '[Xong đợt]');
    await expectKept(AppStrings.chooseUpgradeCta);
    await passClear(tester);
    await expectKept(AppStrings.upgradeOddsLink);
    await tap(tester, cardTitles(tester).first);
    await expectKept(AppStrings.shopTitle);
    await tap(tester, AppStrings.enterWave(2));
    await tap(tester, '[Gục ngã]');
    await expectKept(AppStrings.defeated);
    await tap(tester, AppStrings.declineRevive);
    await expectKept(AppStrings.diedTitle);
  });

  testWidgets('an ad covering the app does not pause the revived run', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.watchToRevive);
    moveToBackground(tester);
    ads.earn();
    // Người chơi còn rời app lần nữa khi quảng cáo đang mở.
    await returnToApp(tester);
    moveToBackground(tester);
    expect(game(tester).paused, isTrue);
    // Quảng cáo đóng trước khi app báo đã quay lại, như trên Android.
    ads.close();
    await returnToApp(tester);
    expect(find.text(AppStrings.paused), findsNothing);
    expect(game(tester).paused, isFalse);
  });

  testWidgets('the consent form does not pause a wave', (tester) async {
    await start(tester);
    await play(tester);
    ads.status = ads.status.copyWith(isShowing: true);
    moveToBackground(tester);
    await returnToApp(tester);
    expect(game(tester).paused, isTrue);
    ads.status = ads.status.copyWith(isShowing: false);
    await settle(tester);
    expect(find.text(AppStrings.paused), findsNothing);
    expect(game(tester).paused, isFalse);
  });

  for (final (ending, title, detail, color) in [
    (
      RunEnding.won,
      'XONG MAP 1!',
      'Bạn đã hạ Vua Ốc Bươu',
      const Color(0xFFFFD60A),
    ),
    (
      RunEnding.died,
      'GỤC NGÃ',
      'Bạn dừng ở đợt 1 / 10',
      const Color(0xFFFB7185),
    ),
    (
      RunEnding.timeUp,
      'HẾT GIỜ',
      'Vua Ốc Bươu vẫn còn sống',
      const Color(0xFFFB7185),
    ),
    (
      RunEnding.abandoned,
      'KẾT THÚC',
      'Bạn đã bỏ ván ở đợt 1 / 10',
      const Color(0xFFF4F5FF),
    ),
  ]) {
    testWidgets('the result tells a run ended by ${ending.name}', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester, size: const Size(360, 640));
      await play(tester);
      final run = ProviderScope.containerOf(
        tester.element(find.byTooltip(AppStrings.pauseTooltip)),
      ).read(runProvider.notifier);
      switch (ending) {
        case RunEnding.won:
          run.win();
        case RunEnding.died:
          run
            ..die()
            ..declineRevive();
        case RunEnding.timeUp:
          run.loseToClock();
        case RunEnding.abandoned:
          run
            ..pause()
            ..abandon();
      }
      await settle(tester);
      expect(tester.widget<Text>(find.text(title)).style!.color, color);
      expect(find.text(detail), findsOneWidget);
    });
  }

  testWidgets('enemy projectiles stand still while the run is paused', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    final fire = game(tester).enemyFire
      ..shoot(
        EnemyType.slime,
        Balance.enemies[EnemyType.slime]!.attack,
        damage: 6,
        from: Vector2(100, 100),
        target: Vector2(500, 100),
      );
    await tester.pump(const Duration(milliseconds: 100));
    await pause(tester);
    final paused = fire.projectiles.single.position.clone();
    expect(paused.x, greaterThan(100));
    await settle(tester);
    expect(fire.projectiles.single.position, paused);
  });

  testWidgets('settings opens the licences and comes back', (tester) async {
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['sample_package'], 'Sample licence'),
      ),
    );
    addTearDown(LicenseRegistry.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, size: const Size(320, 568));
    await tap(tester, AppStrings.settings);
    await tap(tester, AppStrings.licenses);
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text(AppStrings.appName), findsOneWidget);
    await tap(tester, 'sample_package');
    expect(find.text('Sample licence'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    expect(find.byType(LicensePage), findsNothing);
    expect(find.text(AppStrings.settingsTitle), findsOneWidget);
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
    await play(tester);
    await tap(tester, '[Lên cấp]');
    await tap(tester, '[Xong đợt]');
    await passClear(tester);
    await tap(tester, AppStrings.upgradeOddsLink);
    await tap(tester, AppStrings.shopTab);
    await tap(tester, AppStrings.understood);
    await tap(tester, cardTitles(tester).first);
    await tap(tester, AppStrings.statsLink);
    await tap(tester, AppStrings.backToShop);
    await tap(tester, AppStrings.enterWave(2));
    await pause(tester);
    await tap(tester, AppStrings.resume);
    await tap(tester, '[Tới trùm]');
    await passClear(tester);
    await tap(tester, AppStrings.enterWave(10));
    expect(find.text(AppStrings.bossNameUpper(0)), findsOneWidget);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.declineRevive);
    expect(find.text(AppStrings.diedTitle), findsOneWidget);
    await tap(tester, AppStrings.home);
    await tap(tester, AppStrings.play);
    await tap(tester, AppStrings.nextPickCharacter);
    await tap(tester, AppStrings.playerLevel(20));
  });

  testWidgets('video buttons are hidden until an ad is loaded', (tester) async {
    ads.status = ads.status.copyWith(rewardedReady: false);
    await start(tester);
    await play(tester);
    await tap(tester, '[Gục ngã]');
    expect(find.text(AppStrings.watchToRevive), findsNothing);
    ads.status = ads.status.copyWith(rewardedLoading: true);
    await settle(tester);
    await tap(tester, AppStrings.videoLoading);
    expect(ads.rewardedShown, 0);
    ads.status = ads.status.copyWith(
      rewardedReady: true,
      rewardedLoading: false,
    );
    await settle(tester);
    expect(find.text(AppStrings.watchToRevive), findsOneWidget);
  });

  testWidgets('closing a rewarded ad early leaves the choice open', (
    tester,
  ) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.watchToRevive);
    ads.close();
    await settle(tester);
    expect(find.text(AppStrings.watchToRevive), findsOneWidget);
    expect(game(tester).paused, isTrue);
  });

  testWidgets('leaving the third cleared map waits for the interstitial', (
    tester,
  ) async {
    await start(tester, stored: {'progress.completed_runs': 1});
    await play(tester);
    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.home);
    expect(ads.interstitialsShown, 0);
    await play(tester);

    await tap(tester, '[Thắng]');
    await tap(tester, AppStrings.home);
    expect(ads.interstitialsShown, 1);
    expect(find.text(AppStrings.mapClearedTitle(1)), findsOneWidget);
    expect(game(tester).paused, isTrue);
    ads.close();
    await settle(tester);
    expect(find.text(AppStrings.mapClearedTitle(1)), findsNothing);
    expect(find.text(AppStrings.play), findsOneWidget);
  });

  testWidgets('home shows the banner and sells upgrades', (tester) async {
    await start(tester, stored: {'progress.coins': 60});
    expect(find.text('banner'), findsOneWidget);
    // Nâng cấp vĩnh viễn nay ở màn riêng.
    await tap(tester, AppStrings.homeUpgradesCard);
    expect(find.text(AppStrings.upgradesTitle), findsOneWidget);
    // Mua một nấc Máu (50 xu); nấc kế (100 xu) không đủ tiền.
    await tester.tap(find.text(AppStrings.upgradeCostLabel(50)).first);
    await settle(tester);
    await tester.tap(find.byTooltip(AppStrings.back));
    await settle(tester);
    expect(find.text('banner'), findsOneWidget);
    await play(tester);
    expect(find.text('banner'), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    );
    // 100 gốc, 10 của Gà Chọi, 10 của một nấc Máu.
    expect(container.read(runProvider).maxHp, 120);
  });

  testWidgets('home opens the daily quests and shows pending rewards', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.homeDailyCard);
    expect(find.text(AppStrings.dailyQuestsTitle), findsOneWidget);
    await tester.tap(find.byTooltip(AppStrings.back));
    await settle(tester);
    expect(find.text(AppStrings.play), findsOneWidget);
  });

  testWidgets('home shows the level, the best score and the coins', (
    tester,
  ) async {
    await start(
      tester,
      stored: {
        'progress.best_score': 1800,
        'progress.coins': 240,
        'progress.total_xp': 5400 + 700,
      },
    );
    expect(find.text('Level 7 · Kỷ lục 1.800 · 240 xu'), findsOneWidget);
  });

  testWidgets('a locked character can be previewed but not used', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, AppStrings.play);
    await tap(tester, AppStrings.nextPickCharacter);
    await tap(tester, 'Level 4');
    expect(find.text('Robot Bíp Giao Hàng'), findsOneWidget);
    expect(find.text('+4 giáp'), findsOneWidget);
    expect(find.text('−10% tốc độ chạy'), findsOneWidget);
    await tap(tester, AppStrings.unlocksAtLevel(4));
    expect(find.text(AppStrings.charactersTitle), findsOneWidget);
    await tap(tester, 'Level 1');
    await tap(tester, AppStrings.nextPickWeapon);
    await tap(tester, AppStrings.enterWave(1));
    expect(game(tester).skin, Skin.chicken);
  });

  testWidgets('the map screen locks later maps and carries the choice', (
    tester,
  ) async {
    await start(tester, stored: {'progress.unlocked_maps': 2});
    await tap(tester, AppStrings.play);
    expect(find.text(AppStrings.mapName(0)), findsOneWidget);
    // Bản đồ 3 còn khoá cho tới khi hạ trùm bản đồ 2.
    expect(find.text(AppStrings.mapLockedHint(2)), findsOneWidget);
    await tap(tester, AppStrings.mapName(1)); // Chọn bản đồ 2 đã mở.
    await tap(tester, AppStrings.nextPickCharacter);
    await tap(tester, AppStrings.nextPickWeapon);
    await tap(tester, AppStrings.enterWave(1));
    final run = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    ).read(runProvider);
    expect(run.mapIndex, 1);
  });

  testWidgets('winning a map announces the newly unlocked map', (tester) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Thắng]');
    expect(find.text(AppStrings.mapUnlockedTitle), findsOneWidget);
    expect(
      find.text(AppStrings.mapUnlocked(AppStrings.mapName(1))),
      findsOneWidget,
    );
  });

  testWidgets('replaying an already-cleared map announces nothing new', (
    tester,
  ) async {
    await start(tester, stored: {'progress.unlocked_maps': 5});
    await play(tester);
    await tap(tester, '[Thắng]');
    expect(find.text(AppStrings.mapUnlockedTitle), findsNothing);
  });

  testWidgets('the chosen character and weapon enter the run and are '
      'remembered', (tester) async {
    await start(tester, stored: {'progress.total_xp': 400});
    await tap(tester, AppStrings.play);
    await tap(tester, AppStrings.nextPickCharacter);
    await tap(tester, 'Level 2');
    await tap(tester, AppStrings.nextPickWeapon);
    await tap(tester, 'Phi tiêu');
    await tap(tester, AppStrings.enterWave(1));
    expect(game(tester).skin, Skin.ninjaCat);
    final run = ProviderScope.containerOf(
      tester.element(find.byTooltip(AppStrings.pauseTooltip)),
    ).read(runProvider);
    expect(run.maxHp, 85);
    expect(run.loadout.weapons.single.type, WeaponType.dart);

    // Thua để về màn Kết quả (màn có nút Chơi lại), rồi chơi lại.
    await tap(tester, '[Gục ngã]');
    await tap(tester, AppStrings.declineRevive);
    await tap(tester, AppStrings.playAgain);
    expect(find.text('Mèo Cậu Ấm'), findsOneWidget);
    // Quay lại từ Chọn nhân vật thì về Trang chủ, không về ván đã xong.
    await tester.tap(find.byTooltip(AppStrings.back));
    await settle(tester);
    expect(find.text(AppStrings.play), findsOneWidget);
  });

  testWidgets('result videos add 20 coins each time and no xp', (tester) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Thắng]');
    final progress = ProviderScope.containerOf(
      tester.element(find.text(AppStrings.mapClearedTitle(1))),
    ).read(progressRepositoryProvider);
    final before = progress.current;
    await watchAd(tester, AppStrings.watchForCoins(20));
    await watchAd(tester, AppStrings.watchForCoins(20));
    expect(progress.current.coins, before.coins + 40);
    expect(progress.current.totalXp, before.totalXp);
  });

  testWidgets(
    'the new character card opens the characters, then goes back home',
    (tester) async {
      await start(tester, stored: {'progress.completed_runs': 2});
      await play(tester);
      final run = ProviderScope.containerOf(
        tester.element(find.byTooltip(AppStrings.pauseTooltip)),
      ).read(runProvider.notifier);
      for (var i = 0; i < 40; i++) {
        run.addKill();
      }
      run.win();
      await settle(tester);
      expect(find.text(AppStrings.mapClearedTitle(1)), findsOneWidget);
      expect(find.text('Mèo Cậu Ấm'), findsOneWidget);

      // Rời màn kết quả bằng thẻ cũng theo luật quảng cáo xen kẽ.
      await tap(tester, AppStrings.newSkin);
      expect(ads.interstitialsShown, 1);
      expect(find.text(AppStrings.charactersTitle), findsNothing);
      ads.close();
      await settle(tester);
      expect(find.text(AppStrings.charactersTitle), findsOneWidget);
      // Không tự đổi nhân vật của người chơi.
      expect(find.text('Gà Chọi'), findsOneWidget);
      await tester.tap(find.byTooltip(AppStrings.back));
      await settle(tester);
      expect(find.text(AppStrings.play), findsOneWidget);
    },
  );

  testWidgets('no new character card when none was unlocked', (tester) async {
    await start(tester);
    await play(tester);
    await tap(tester, '[Thắng]');
    expect(find.text(AppStrings.mapClearedTitle(1)), findsOneWidget);
    expect(find.text(AppStrings.newSkin), findsNothing);
  });
}
