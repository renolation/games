import 'package:flame/components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  const size = Balance.arenaSize;
  const tolerance = 0.01;

  const safeArea = EdgeInsets.only(top: 59, bottom: 34);

  final screens = {
    'design size': Vector2(390, 844),
    'small phone': Vector2(320, 568),
    'tall phone': Vector2(412, 915),
    'tablet': Vector2(1024, 1366),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets(
      'camera shows the player clear of the HUD at every edge on a $name',
      (tester) async {
        final (:game, state: _) = await pumpSurvivalGame(
          tester,
          screen: screen,
          safeArea: safeArea,
        );

        final start = game.camera.visibleWorldRect;
        expect(start.center.dx, closeTo(size / 2, tolerance));
        expect(start.center.dy, closeTo(size / 2, tolerance));
        expect(
          start.width,
          greaterThanOrEqualTo(Balance.viewWidth - tolerance),
        );
        expect(
          start.height,
          greaterThanOrEqualTo(Balance.viewHeight - tolerance),
        );

        for (final corner in [
          Vector2.zero(),
          Vector2(size, 0),
          Vector2(0, size),
          Vector2.all(size),
        ]) {
          game.player.position.setFrom(corner);
          game.update(0);
          final view = game.camera.visibleWorldRect;
          final zoom = game.camera.viewfinder.zoom;
          expect(
            corner.x == 0 ? view.left : view.right,
            closeTo(corner.x, tolerance),
          );
          // Lùi quá biên đúng bằng phần bị HUD hoặc cần ảo che.
          final top = (corner.y - view.top) * zoom;
          final bottom = (view.bottom - corner.y) * zoom;
          if (corner.y == 0) {
            expect(top, closeTo(safeArea.top + 100, tolerance));
          } else {
            expect(bottom, closeTo(game.joystick.coveredHeight, tolerance));
          }
        }
      },
    );
  }

  testWidgets('camera stays inside the arena after the screen is resized', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(
      tester,
      screen: Vector2(390, 844),
      safeArea: safeArea,
    );
    tester.view.physicalSize = const Size(1024, 1366);
    await tester.pump();
    await tester.pump();
    game.player.position.setZero();
    game.update(0);
    final view = game.camera.visibleWorldRect;
    expect(view.left, closeTo(0, tolerance));
    expect(
      view.top * game.camera.viewfinder.zoom,
      closeTo(-safeArea.top - 100, tolerance),
    );
  });

  testWidgets('starting a run puts the player and camera back in the middle', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(
      tester,
      screen: Vector2(390, 844),
      safeArea: safeArea,
    );
    game.player.position.setValues(100, 100);
    game.update(0);
    game
      ..startWave()
      ..update(0);
    expect(game.player.position, Vector2.all(size / 2));
    expect(game.camera.visibleWorldRect.center.dx, closeTo(size / 2, 0.01));
  });
}
