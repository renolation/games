import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/player.dart';

void main() {
  const center = Balance.arenaSize / 2;
  const min = Balance.playerRadius;
  const max = Balance.arenaSize - Balance.playerRadius;

  test('starts in the middle and stays there without input', () {
    final player = Player()..update(1);
    expect(player.position, Vector2.all(center));
  });

  test('speed follows how far the stick is pushed', () {
    final full = Player()..direction.setValues(1, 0);
    final half = Player()..direction.setValues(0, -0.5);
    full.update(1);
    half.update(1);
    expect(full.position, Vector2(center + Balance.playerSpeed, center));
    expect(half.position, Vector2(center, center - Balance.playerSpeed / 2));
  });

  test('distance does not depend on frame rate', () {
    final smooth = Player()..direction.setValues(0.6, 0.8);
    final choppy = Player()..direction.setValues(0.6, 0.8);
    for (var i = 0; i < 60; i++) {
      smooth.update(1 / 60);
    }
    for (var i = 0; i < 10; i++) {
      choppy.update(1 / 10);
    }
    expect(smooth.position, closeToVector(choppy.position, 0.01));
  });

  test('stays inside the arena and slides along the edge', () {
    final player = Player()..direction.setValues(-0.6, -0.8);
    player.update(60);
    expect(player.position, Vector2.all(min));

    player.direction.setValues(-0.6, 0.8);
    player.update(1);
    expect(player.position.x, min);
    expect(player.position.y, closeTo(min + 0.8 * Balance.playerSpeed, 0.01));

    player.direction.setValues(0.6, 0.8);
    player.update(60);
    expect(player.position, Vector2.all(max));
  });
}
