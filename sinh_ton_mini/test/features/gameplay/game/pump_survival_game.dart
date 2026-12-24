import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

import '../../../support/fakes.dart';

typedef TestRun = ({SurvivalGame game, RunState Function() state});

const frame = 1 / 60;

/// Chạy từng frame và nhường microtask để hitbox kịp tải.
Future<void> runGame(
  WidgetTester tester,
  SurvivalGame game,
  double seconds, {
  void Function()? eachFrame,
}) async {
  for (var i = 0; i < (seconds / frame).round(); i++) {
    game.update(frame);
    eachFrame?.call();
    await tester.idle();
  }
}

/// `RiverpodGameMixin` chỉ chạy được bên trong `RiverpodAwareGameWidget`. Vòng
/// lặp của widget không tự trôi vì test không pump thêm thời gian; mỗi test tự
/// gọi `game.update`. File test phải gọi [preloadGameImages] trong `setUpAll`.
Future<TestRun> pumpSurvivalGame(
  WidgetTester tester, {
  Vector2? screen,
  EdgeInsets safeArea = EdgeInsets.zero,
  Skin skin = Skin.chicken,
  Map<String, Object> stored = const {},
}) async {
  tester.view
    ..physicalSize = (screen ?? Vector2(390, 844)).toSize()
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final game = SurvivalGame(random: Random(3), safeArea: safeArea, skin: skin);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(stored: stored),
      child: RiverpodAwareGameWidget<SurvivalGame>(
        key: GlobalKey<RiverpodAwareGameWidgetState<SurvivalGame>>(),
        game: game,
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(RiverpodAwareGameWidget<SurvivalGame>)),
  );
  // Trong app, GameScreen giữ provider autoDispose này sống.
  container.listen(runProvider, (_, _) {});
  await tester.pump();
  await tester.pump();
  return (game: game, state: () => container.read(runProvider));
}
