import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/tutorial/presentation/widgets/coach_overlay.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';
import '../../support/newcomer.dart';

void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = [
      ...await testOverrides(isNewcomer: true),
      randomProvider.overrideWithValue(GameRandom(4)),
    ];
  });

  ProviderContainer gameOf(WidgetTester tester) => Newcomer(tester).game;

  Future<void> wait(WidgetTester tester, [int frames = 12]) =>
      Newcomer(tester).wait(frames);

  /// Từ màn mở game tới lúc vào thành.
  Future<Newcomer> enterCity(
    WidgetTester tester, {
    Size size = const Size(390, 848),
  }) async {
    setScreen(
      tester,
      size,
      padding: const EdgeInsets.only(top: 59, bottom: 34),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const TamQuocApp()),
    );
    final player = Newcomer(tester);
    await player.enterCity();
    return player;
  }

  CoachOverlay overlayOf(WidgetTester tester) => Newcomer(tester).overlay;

  for (final size in const [
    Size(390, 848),
    Size(360, 640),
    Size(430, 932),
    Size(820, 1180),
  ]) {
    testWidgets('người mới bấm theo ngón tay là qua mọi mục đầu, máy $size', (
      tester,
    ) async {
      await enterCity(tester, size: size);
      final game = gameOf(tester);
      final finished = <String>{};
      final spots = <String>[];
      for (var i = 0; i < 260; i++) {
        final facts = game.read(tutorialFactsProvider);
        finished.addAll(['first', 'team'].where(facts.isFinished));
        if (finished.length == 2 && game.read(tutorialProvider) == null) break;
        expect(tester.takeException(), isNull);
        if (find.byType(CoachOverlay).evaluate().isNotEmpty) {
          final overlay = overlayOf(tester);
          spots.add(overlay.step.spot);
          // Chạm ra ngoài chỗ sáng không được có tác dụng.
          if (!overlay.step.isInfo) {
            await tester.tapAt(Offset(size.width / 2, 4));
            await tester.pump();
            expect(overlayOf(tester).step.spot, overlay.step.spot);
          }
          await tester.tapAt(
            tester.getCenter(find.byKey(CoachOverlay.holeKey)),
          );
          await wait(tester);
        } else if (find.text(AppStrings.claim).evaluate().isNotEmpty) {
          await tester.tap(find.text(AppStrings.claim).last);
          await wait(tester);
        } else {
          if (find.text(AppStrings.battleSkip).evaluate().isNotEmpty) {
            await tester.tap(
              find.text(AppStrings.battleSkip),
              warnIfMissed: false,
            );
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await wait(tester, 4);
        }
      }
      expect(
        finished,
        {'first', 'team'},
        reason:
            '$spots ${[for (final e in find.byType(Text).evaluate()) (e.widget as Text).data]}',
      );
      expect(spots, contains('battle.rage'));
      expect(game.read(rosterProvider)['truong_phi']!.level, 2);
      expect(
        game.read(lineupsProvider).of(LineupKind.campaign).slots,
        hasLength(5),
      );
      expect(
        game.read(campaignProvider).normalCleared,
        greaterThanOrEqualTo(1),
      );
    });
  }

  testWidgets('theo ngón tay từ lần đầu mở app tới hết ải 2-1', (tester) async {
    final player = await enterCity(tester);
    final campaign = player.game;
    await player.play(
      isDone: () => campaign.read(campaignProvider).normalCleared >= 16,
    );
    expect(
      player.spots,
      containsAll(['bag.use', 'breakthrough.go', 'idle.claim']),
    );
  });

  testWidgets('có hướng dẫn đang đợi thì màn thắng không mời đánh tiếp', (
    tester,
  ) async {
    final player = await enterCity(tester);
    final campaign = player.game;
    Future<void> win(int count) => player.play(
      isDone: () =>
          campaign.read(campaignProvider).normalCleared >= count &&
          find.text(AppStrings.battleWin).evaluate().isNotEmpty,
    );

    await win(2);
    expect(find.text(AppStrings.nextStage('1-3')), findsOneWidget);
    // Ải 1-4 cần nâng đội trước, hướng dẫn việc đó đợi ở bản đồ.
    await win(3);
    expect(find.text(AppStrings.battleLeave), findsOneWidget);
    expect(find.text(AppStrings.nextStage('1-4')), findsNothing);
    final next = campaign.read(campaignControllerProvider).nextMission()!;
    expect(next.ally.name, 'Lạc Long');
  });

  testWidgets('được dẫn thì mỗi tướng chỉ bấm một lần là đủ cấp', (
    tester,
  ) async {
    final player = await enterCity(tester);
    final game = player.game;
    await player.play(
      isDone: () => game.read(tutorialProvider)?.section.id == 'train9',
    );
    player.spots.clear();
    await player.play(
      isDone: () => game.read(tutorialProvider)?.step.spot == 'map.drum',
    );
    expect(player.spots.where((spot) => spot == 'train.one'), hasLength(5));
    final team = game.read(lineupsProvider).of(LineupKind.campaign).slots;
    for (final id in team.values) {
      expect(game.read(rosterProvider)[id]!.level, 9);
    }
  });

  testWidgets('bỏ qua vẫn đủ tướng và quà, không hiện lại', (tester) async {
    await enterCity(tester);
    final game = gameOf(tester);
    final before = game.read(walletProvider)[GameResource.jade];
    await tester.tap(find.text(AppStrings.skip));
    await wait(tester);
    expect(find.text('Quà Tân Thủ'), findsOneWidget);
    expect(game.read(walletProvider)[GameResource.jade], before + 200);
    expect(
      game.read(lineupsProvider).of(LineupKind.campaign).contains('truong_phi'),
      isTrue,
    );
    await tester.tap(find.text(AppStrings.claim).last);
    await wait(tester);
    expect(game.read(tutorialFactsProvider).isFinished('first'), isTrue);
  });

  testWidgets('thua trận rồi về thành thì hướng dẫn chỉ lại, không kẹt', (
    tester,
  ) async {
    await enterCity(tester);
    final controller = gameOf(tester).read(tutorialProvider.notifier);
    while (gameOf(tester).read(tutorialProvider)!.step.spot != 'battle.leave') {
      controller.advance();
    }
    await wait(tester, 20);
    expect(overlayOf(tester).step.spot, 'city.recruit');
  });

  testWidgets('bỏ qua mọi hướng dẫn thì thua được và có chỗ chỉ đường', (
    tester,
  ) async {
    final player = await enterCity(tester);
    final game = player.game;
    await player.play(
      skipsGuide: true,
      isDone: () => find.text(AppStrings.getStronger).evaluate().isNotEmpty,
    );
    // Sau trận thua thì làm theo ngón tay, vẫn đi tiếp được.
    final cleared = game.read(campaignProvider).normalCleared;
    await player.play(
      isDone: () => game.read(campaignProvider).normalCleared > cleared,
    );
  });
}
