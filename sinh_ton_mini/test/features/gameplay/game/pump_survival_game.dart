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

/// `RiverpodGameMixin` chỉ chạy được bên trong `RiverpodAwareGameWidget`. Vòng
/// lặp của widget không tự trôi vì test không pump thêm thời gian; mỗi test tự
/// gọi `game.update`. File test phải gọi [preloadSkinImages] trong `setUpAll`.
Future<TestRun> pumpSurvivalGame(
  WidgetTester tester, {
  Vector2? screen,
  EdgeInsets safeArea = EdgeInsets.zero,
  Skin skin = Skin.chicken,
}) async {
  tester.view
    ..physicalSize = (screen ?? Vector2(390, 844)).toSize()
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final game = SurvivalGame(random: Random(3), safeArea: safeArea, skin: skin);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(),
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
