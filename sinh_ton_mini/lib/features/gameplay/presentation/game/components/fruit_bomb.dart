import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../survival_game.dart';
import 'hazard.dart';

/// Trái sầu riêng Vua Sầu Riêng thả xuống: báo trước một lát rồi nổ, gây sát
/// thương trong bán kính và để lại mùi hại.
class FruitBomb extends PositionComponent with HasGameReference<SurvivalGame> {
  FruitBomb(Vector2 at) : super(anchor: Anchor.center, position: at) {
    size.setAll(Balance.fruitBombRadius * 2);
  }

  static const _color = Color(0xFFF59E0B);
  static final _fill = Paint();
  static final _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = _color;

  double _warnLeft = Balance.fruitBombWarn;

  @override
  void update(double dt) {
    super.update(dt);
    _warnLeft -= dt;
    if (_warnLeft > 0) return;
    _explode();
    game.endBossAttack(this);
  }

  void _explode() {
    final player = game.player;
    if (!player.isInvulnerable &&
        player.position.distanceTo(position) <= Balance.fruitBombRadius) {
      player.takeHit(Balance.fruitBombDamage, from: position);
    }
    game.spawnHazard(
      position.clone(),
      kind: HazardKind.smell,
      radius: Balance.smellRadius,
      dps: Balance.smellDamagePerSecond,
      duration: Balance.smellDuration,
    );
  }

  @override
  void render(Canvas canvas) {
    // Vòng trong co lại dần để báo sắp nổ.
    final grown = 1 - (_warnLeft / Balance.fruitBombWarn).clamp(0.0, 1.0);
    final center = Offset(width / 2, height / 2);
    _fill.color = _color.withValues(alpha: 0.12 + 0.22 * grown);
    canvas
      ..drawCircle(center, Balance.fruitBombRadius, _fill)
      ..drawCircle(center, Balance.fruitBombRadius, _ring)
      ..drawCircle(center, Balance.fruitBombRadius * (1 - 0.65 * grown), _ring);
  }
}
