import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/entities/formation_shape.dart';

import '../support/fakes.dart';

void main() {
  late FakeAudio audio;
  late FlushCountingStore store;
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    audio = FakeAudio();
    store = FlushCountingStore();
    overrides = await testOverrides(audio: audio, store: store);
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const TamQuocApp()),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> goBack(WidgetTester tester) =>
      tap(tester, find.bySemanticsLabel(AppStrings.back).last);

  Finder tab(String label) => find.bySemanticsLabel(RegExp('^$label')).last;

  for (final (name, size, padding) in const [
    ('iPhone 14', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
    ('Android nhỏ', Size(360, 640), EdgeInsets.only(top: 24)),
    ('Android dài', Size(412, 915), EdgeInsets.only(top: 32, bottom: 24)),
    ('tablet', Size(800, 1280), EdgeInsets.only(top: 24)),
  ]) {
    testWidgets('đi hết các màn không tràn chữ trên $name', (tester) async {
      setScreen(tester, size, padding: padding);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester);
      expect(tester.takeException(), isNull);

      await tap(tester, find.text(AppStrings.challenge));
      expect(find.text(AppStrings.firstReward), findsOneWidget);
      await tap(tester, find.text(AppStrings.formation).last);
      await tap(tester, find.textContaining(AppStrings.formationShape));
      await tap(tester, find.text(AppStrings.shape(FormationShape.crane)));
      expect(
        find.textContaining(AppStrings.shape(FormationShape.crane)),
        findsOneWidget,
      );
      await tap(tester, find.text(AppStrings.quickFill));
      await tap(tester, find.text(AppStrings.save));
      await tap(tester, find.bySemanticsLabel(AppStrings.close).last);

      await tap(tester, find.bySemanticsLabel(AppStrings.difficultyLabel).last);
      await goBack(tester);
      await tap(
        tester,
        find.bySemanticsLabel(RegExp('^${AppStrings.milestonesIcon}')).last,
      );
      await goBack(tester);

      await tap(tester, tab(AppStrings.tabHeroes));
      await tap(tester, find.text(AppStrings.codex).last);
      await tap(tester, find.text(AppStrings.claimAll));
      await tap(tester, find.text(AppStrings.done).last);
      await tap(tester, find.text(AppStrings.bonds).last);
      await tap(tester, find.bySemanticsLabel(RegExp('^Quan Vũ')).first);
      expect(find.text(AppStrings.notMet), findsOneWidget);
      await tap(tester, find.text(AppStrings.codexSkills));
      expect(find.text(AppStrings.train), findsNothing);
      await goBack(tester);
      await goBack(tester);
      await goBack(tester);
      await tap(tester, find.text('Hoàng Trung'));
      await tap(tester, find.text(AppStrings.basicAttack));
      await tap(tester, find.bySemanticsLabel(AppStrings.close).last);
      await tap(tester, find.bySemanticsLabel(AppStrings.factionRules).last);
      await tap(tester, find.bySemanticsLabel(AppStrings.close).last);
      await tap(tester, find.text(AppStrings.train));
      await tap(tester, find.text(AppStrings.levelFive));
      expect(find.text(AppStrings.levelOf(6, 20)), findsOneWidget);
    });
  }

  testWidgets('hết vàng thì chỉ chỗ kiếm', (tester) async {
    setScreen(tester, const Size(390, 844));
    await start(tester);
    await tap(tester, tab(AppStrings.tabHeroes));
    await tap(tester, find.text('Hoàng Trung'));
    await tap(tester, find.text(AppStrings.train));
    for (var i = 0; i < 12; i++) {
      if (find.text(AppStrings.whereToGet).evaluate().isNotEmpty) break;
      await tap(tester, find.text(AppStrings.levelFive));
    }
    expect(find.text(AppStrings.whereToGet), findsOneWidget);
    await tap(tester, find.text(AppStrings.goTo).first);
    expect(find.text(AppStrings.challenge), findsOneWidget);
  });

  testWidgets('chạm tướng rồi chạm ô khác thì tướng đổi chỗ', (tester) async {
    setScreen(tester, const Size(390, 844));
    await start(tester);
    await tap(tester, find.text(AppStrings.challenge));
    await tap(tester, find.text(AppStrings.formation).last);
    // Đội hình đầu dùng 5 ô, ô nào cũng có người.
    expect(find.text(AppStrings.emptySlot), findsNothing);
    await tap(tester, find.bySemanticsLabel(RegExp('^Hoàng Trung')).first);
    expect(find.text(AppStrings.emptySlot), findsOneWidget);
    await tap(tester, find.bySemanticsLabel(RegExp('^Hoàng Trung')).first);
    expect(find.text(AppStrings.emptySlot), findsNothing);
  });

  testWidgets('mở app thì nạp âm thanh, ẩn app thì ghi hết xuống đĩa', (
    tester,
  ) async {
    await start(tester);
    expect(audio.isLoaded, isTrue);
    expect(store.flushes, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(store.flushes, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
