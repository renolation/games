import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../survival_game.dart';

/// Cầu nước Thuồng Luồng phun ra: bay ngang sân, lớn dần, gây hại khi người
/// chơi đứng trong.
class WaterOrb extends PositionComponent with HasGameReference<SurvivalGame> {
  WaterOrb(Vector2 at, Vector2 velocity)
    : _velocity = velocity.clone(),
      super(anchor: Anchor.center, position: at);

  static const _color = Color(0xFF38BDF8);
  static final _fill = Paint()..color = _color.withValues(alpha: 0.26);
  static final _ring = Paint()
    ..color = _color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  final Vector2 _velocity;
  double _radius = Balance.waterOrbStartRadius;
  double _life = Balance.waterOrbLife;

  double get radius => _radius;

  @override
  void update(double dt) {
    super.update(dt);
    _life -= dt;
    if (_life <= 0) return game.endBossAttack(this);
    position.addScaled(_velocity, dt);
    _radius = min(
      Balance.waterOrbMaxRadius,
      _radius + Balance.waterOrbGrowth * dt,
    );
    final reach = _radius + Balance.playerRadius;
    if (!game.player.isInvulnerable &&
        game.player.position.distanceTo(position) <= reach) {
      game.burnPlayer(Balance.waterOrbDamagePerSecond * dt);
    }
  }

  @override
  void render(Canvas canvas) {
    canvas
      ..drawCircle(Offset.zero, _radius, _fill)
      ..drawCircle(Offset.zero, _radius, _ring);
  }
}
