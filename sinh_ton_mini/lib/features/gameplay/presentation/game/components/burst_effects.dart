import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';

/// Vòng sáng lan ra cùng vài hạt bắn tung khi quái chết. Chỉ để nhìn; không
/// tính sát thương hay va chạm.
class DeathPop extends Component {
  DeathPop({
    required Vector2 center,
    required double radius,
    required Color color,
    required Random random,
    int sparks = Balance.deathPopSparks,
  }) : _center = center.toOffset(),
       _radius = radius {
    _color = color;
    for (var i = 0; i < sparks; i++) {
      final angle = random.nextDouble() * 2 * pi;
      // Hạt bắn ra nhanh chậm khác nhau cho tự nhiên.
      final speed = radius * (4 + random.nextDouble() * 4);
      _sparks.add(Offset(cos(angle) * speed, sin(angle) * speed));
    }
  }

  final Offset _center;
  final double _radius;
  late final Color _color;
  final List<Offset> _sparks = [];
  final _paint = Paint();
  final _ringPaint = Paint()..style = PaintingStyle.stroke;

  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= Balance.deathPopDuration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final t = _age / Balance.deathPopDuration; // 0..1
    final fade = 1 - t;

    _ringPaint
      ..color = _color.withValues(alpha: fade * 0.5)
      ..strokeWidth = 1 + 3 * fade;
    canvas.drawCircle(_center, _radius * (0.6 + t * 1.4), _ringPaint);

    _paint.color = _color.withValues(alpha: fade);
    final size = 1 + 3 * fade;
    for (final velocity in _sparks) {
      canvas.drawCircle(_center + velocity * _age, size, _paint);
    }
  }
}
