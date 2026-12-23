import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/drawing/character_drawings.dart';
import '../../../domain/balance.dart';
import '../survival_game.dart';

/// Viên XP rơi ra khi hạ địch. Lấy từ pool, nên mọi trạng thái phải được đặt
/// lại trong [drop].
class XpOrb extends PositionComponent with HasGameReference<SurvivalGame> {
  XpOrb() : super(size: Vector2(12, 14), anchor: Anchor.center);

  final Vector2 _step = Vector2.zero();
  int value = 0;

  /// Đã lọt vào vùng hút thì bay tới cùng, kể cả khi người chơi chạy xa.
  bool _isAttracted = false;
  bool _isCollected = true;

  void drop(Vector2 at, int value) {
    this.value = value;
    position.setFrom(at);
    // Viên giá trị cao to hơn để người chơi nhận ra.
    scale.setAll(value > 1 ? 1.5 : 1);
    _isAttracted = false;
    _isCollected = false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isCollected) return;
    _step
      ..setFrom(game.player.position)
      ..sub(position);
    final distance = _step.length;
    _isAttracted = _isAttracted || distance <= game.stats.magnetRadius;
    if (!_isAttracted) return;
    final travel = Balance.xpOrbSpeed * dt;
    if (distance - travel <= Balance.playerRadius) {
      _isCollected = true;
      removeFromParent();
      game.collectXp(value);
      return;
    }
    position.addScaled(_step, min(1, travel / distance));
  }

  @override
  void render(Canvas canvas) {
    canvas.translate(size.x / 2, size.y / 2);
    drawXpOrb(canvas);
  }
}
