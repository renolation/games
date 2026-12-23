import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../core/drawing/character_drawings.dart';
import '../../../domain/balance.dart';
import '../../../domain/entities/enemy_type.dart';
import '../survival_game.dart';

/// Địch lấy từ pool, nên mọi trạng thái phải được đặt lại trong [spawn].
class Enemy extends PositionComponent with HasGameReference<SurvivalGame> {
  Enemy() : super(anchor: Anchor.center);

  /// Dừng khi đã lấn vào người chơi một đoạn, để vẫn chạm mà không chồng khít.
  static const _contactRatio = 0.7;

  final Vector2 _step = Vector2.zero();
  EnemyType type = EnemyType.slime;
  late EnemyStats stats;
  double hp = 0;

  /// Component chỉ rời cây ở frame sau, nên cần cờ này để địch vừa chết không
  /// gây sát thương hay nhận đạn nữa.
  bool isAlive = false;

  void spawn(EnemyType type, Offset at) {
    this.type = type;
    stats = Balance.enemies[type]!;
    hp = stats.hp;
    isAlive = true;
    size.setAll(stats.radius * 2);
    position.setValues(at.dx, at.dy);
  }

  @override
  Future<void> onLoad() async {
    // Passive: địch không va chạm với nhau. Solid: đạn nằm lọt bên trong vẫn
    // tính là trúng.
    await add(
      CircleHitbox(isSolid: true, collisionType: CollisionType.passive),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isAlive) return;
    final player = game.player;
    _step
      ..setFrom(player.position)
      ..sub(position);
    final distance = _step.length;
    final gap =
        distance - (stats.radius + Balance.playerRadius) * _contactRatio;
    if (gap <= 0) return;
    final travel = stats.speed * dt;
    _step.scale((travel < gap ? travel : gap) / distance);
    position.add(_step);
  }

  @override
  void render(Canvas canvas) {
    canvas.translate(width / 2, height / 2);
    switch (type) {
      case EnemyType.slime:
        drawSlime(canvas);
      case EnemyType.bat:
        drawBat(canvas);
      case EnemyType.giant:
        drawGiant(canvas);
    }
  }
}
