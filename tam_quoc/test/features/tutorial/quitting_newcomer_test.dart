import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';
import '../../support/newcomer.dart';

/// Một người chơi mở app nhiều lần trên cùng một máy.
class _Phone {
  _Phone(this.tester, this.luck);

  final WidgetTester tester;
  final int luck;
  final _store = MemoryStore();
  DateTime now = DateTime(2026, 5, 4, 8);
  int launches = 0;

  Future<Newcomer> open() async {
    rootBundle.clear();
    final overrides = (await tester.runAsync(
      () => testOverrides(store: _store, isNewcomer: true),
    ))!;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(launches++),
        overrides: [
          ...overrides,
          clockProvider.overrideWithValue(() => now),
          randomProvider.overrideWithValue(GameRandom(luck + launches)),
        ],
        child: const TamQuocApp(),
      ),
    );
    return Newcomer(tester);
  }

  Future<Newcomer> reopen() async {
    final player = await open();
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await player.wait(20);
    return player;
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }
}

/// Người mới từ lần mở đầu tiên tới khi mở hết tính năng ở ải 2-5, tắt app bất
/// chợt giữa chừng rồi mở lại.
void main() {
  setUpAll(loadGameFonts);

  for (final (name, skipsGuide, luck, size) in const [
    ('làm theo ngón tay', false, 1, Size(402, 874)),
    ('làm theo ngón tay, máy nhỏ', false, 2, Size(360, 640)),
    ('làm theo ngón tay, iPad', false, 3, Size(768, 1024)),
    ('bỏ qua hết', true, 4, Size(402, 874)),
  ]) {
    testWidgets('người mới hay thoát giữa chừng, $name', (tester) async {
      setScreen(tester, size);
      final random = Random(luck);
      final phone = _Phone(tester, luck);
      var player = await phone.open();
      await player.enterCity();
      bool isFinished() =>
          player.game.read(tutorialFactsProvider).isFinished('arena');
      while (!isFinished() && phone.launches < 60) {
        final steps = 5 + random.nextInt(60);
        var count = 0;
        await player.play(
          isDone: () => count++ > steps || isFinished(),
          skipsGuide: skipsGuide,
          caresAlone: skipsGuide,
        );
        if (isFinished()) break;
        phone.now = phone.now.add(Duration(minutes: random.nextInt(90)));
        player = await phone.reopen();
      }
      expect(
        isFinished(),
        isTrue,
        reason: 'qua ${player.game.read(campaignProvider).normalCleared} ải',
      );
      debugPrint('$name: mở lại ${phone.launches - 1} lần');
      await phone.close();
    });
  }

  testWidgets('tắt app ở từng bước của hai mục đầu, mở lại không bị kẹt', (
    tester,
  ) async {
    setScreen(tester, const Size(402, 874));
    final phone = _Phone(tester, 5);
    var player = await phone.open();
    await player.enterCity();
    final left = <String>{};
    bool isFinished() =>
        player.game.read(tutorialFactsProvider).isFinished('team');
    String? place() {
      final run = player.game.read(tutorialProvider);
      return run == null ? null : '${run.section.id} ${run.step.spot}';
    }

    while (!isFinished()) {
      // Bước vừa tới là tắt ngay, kể cả khi chỗ sáng chưa kịp hiện.
      await player.play(
        isDone: () => isFinished() || !left.contains(place() ?? left.first),
      );
      if (isFinished()) break;
      left.add(place()!);
      player = await phone.reopen();
    }
    expect(left, containsAll(['first draw.open', 'team draw.open']));
    await phone.close();
  });
}
