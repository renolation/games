import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/tutorial/presentation/widgets/coach_overlay.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';

void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = await testOverrides(isNewcomer: true);
  });

  ProviderContainer gameOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));

  Future<void> wait(WidgetTester tester, [int frames = 12]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Từ màn mở game tới lúc vào thành.
  Future<void> enterCity(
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
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await wait(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(AppStrings.next));
      await wait(tester);
    }
    await tester.tap(find.text(AppStrings.naming));
    await wait(tester);
    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();
    await tester.tap(find.text(AppStrings.enterCity));
    expect(gameOf(tester).read(profileProvider).name, isEmpty);
    await tester.enterText(find.byType(TextField), 'Lạc Long');
    await tester.pump();
    await tester.tap(find.text(AppStrings.enterCity));
    await wait(tester, 40);
  }

  CoachOverlay overlayOf(WidgetTester tester) =>
      tester.widget(find.byType(CoachOverlay));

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
}
