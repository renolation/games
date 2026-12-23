import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../core/drawing/character_drawings.dart';
import '../../../domain/balance.dart';
import '../survival_game.dart';
import 'enemy.dart';

class Player extends PositionComponent
    with HasGameReference<SurvivalGame>, CollisionCallbacks {
  Player()
    : super(
        size: Vector2.all(Balance.playerRadius * 2),
        anchor: Anchor.center,
      ) {
    reset();
  }

  static const _blinksPerSecond = 10;

  /// Hướng đi, độ dài từ 0 (đứng yên) đến 1 (hết tốc độ).
  final Vector2 direction = Vector2.zero();
  double speed = Balance.playerSpeed;
  double _invulnerableFor = 0;

  bool get isInvulnerable => _invulnerableFor > 0;

  void reset() {
    direction.setZero();
    position.setAll(Balance.arenaSize / 2);
    _invulnerableFor = 0;
  }

  void makeInvulnerable(double seconds) =>
      _invulnerableFor = max(_invulnerableFor, seconds);

  @override
  Future<void> onLoad() async {
    await add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _invulnerableFor = max(0, _invulnerableFor - dt);

    const nearest = Balance.playerRadius;
    const furthest = Balance.arenaSize - Balance.playerRadius;
    final step = speed * dt;
    position.setValues(
      (position.x + direction.x * step).clamp(nearest, furthest),
      (position.y + direction.y * step).clamp(nearest, furthest),
    );
  }

  /// Flame gọi hàm này ở mọi frame còn chạm, nên đứng yên trong đám địch vẫn
  /// mất máu đều sau mỗi lần hết bất tử.
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (isInvulnerable || other is! Enemy || !other.isAlive) return;
    makeInvulnerable(Balance.hitInvulnerability);
    game.damagePlayer(other.stats.damage);
  }

  @override
  void render(Canvas canvas) {
    // Nhấp nháy khi bất tử.
    if ((_invulnerableFor * _blinksPerSecond).floor().isOdd) return;
    canvas.translate(width / 2, height / 2);
    drawPlayer(canvas, Balance.playerRadius);
  }
}
