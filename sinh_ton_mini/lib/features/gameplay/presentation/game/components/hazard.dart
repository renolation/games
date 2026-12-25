import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../survival_game.dart';

/// Loại vùng gây hại đứng yên trên sân.
enum HazardKind {
  /// Mùi của Sầu Riêng Nổ.
  smell(Color(0xFFB45309)),

  /// Vệt lửa xanh của Ma Trơi.
  fire(Color(0xFF4ADE80));

  const HazardKind(this.color);

  final Color color;
}

/// Vùng gây hại đứng yên, trừ máu đều khi người chơi đứng trong bán kính.
/// Lấy từ pool, nên mọi trạng thái phải được đặt lại trong [ignite].
class Hazard extends PositionComponent with HasGameReference<SurvivalGame> {
  Hazard() : super(anchor: Anchor.center);

  static final _fill = Paint();
  static final _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  HazardKind kind = HazardKind.fire;
  double _radius = 0;
  double _dps = 0;
  double _life = 0;
  double _maxLife = 0;

  /// Vùng còn hiệu lực. Tắt khi hết thời gian hoặc bị dọn giữa đợt.
  bool isActive = false;

  void ignite(
    Vector2 at, {
    required HazardKind kind,
    required double radius,
    required double dps,
    required double duration,
  }) {
    this.kind = kind;
    _radius = radius;
    _dps = dps;
    _life = duration;
    _maxLife = duration;
    isActive = true;
    size.setAll(radius * 2);
    position.setFrom(at);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Component chỉ rời cây ở frame sau, nên phải gỡ lại ở đây.
    if (!isActive) return removeFromParent();
    _life -= dt;
    if (_life <= 0) {
      isActive = false;
      return game.despawnHazard(this);
    }
    final reach = _radius + Balance.playerRadius;
    if (!game.player.isInvulnerable &&
        game.player.position.distanceTo(position) <= reach) {
      game.burnPlayer(_dps * dt);
    }
  }

  @override
  void render(Canvas canvas) {
    // Nhấp nháy 0,5 s cuối để báo sắp tắt.
    if (_life < 0.5 && (_life * 10).floor().isOdd) return;
    final fade = (_life / _maxLife).clamp(0.0, 1.0);
    final center = Offset(width / 2, height / 2);
    _fill.color = kind.color.withValues(alpha: 0.08 + 0.22 * fade);
    _ring.color = kind.color.withValues(alpha: 0.2 + 0.5 * fade);
    canvas
      ..drawCircle(center, _radius, _fill)
      ..drawCircle(center, _radius, _ring);
  }
}
