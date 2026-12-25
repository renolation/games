import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';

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

/// Chữ nổi lên và mờ dần: "+ngọc" khi nhặt, số sát thương khi trúng quái. Chỉ
/// để nhìn.
class FloatingText extends PositionComponent {
  FloatingText(
    this._text, {
    required Vector2 at,
    required Color color,
    double fontSize = 13,
    double rise = Balance.floatTextRise,
    double life = Balance.floatTextLife,
  }) : _painter = TextPaint(
         style: TextStyle(
           color: color,
           fontSize: fontSize,
           fontWeight: FontWeight.w700,
         ),
       ) {
    _rise = rise;
    _life = life;
    position = at.clone();
  }

  final String _text;
  final TextPaint _painter;
  late final double _rise;
  late final double _life;

  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    position.y -= _rise * dt / _life;
    if (_age >= _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final fade = (1 - _age / _life).clamp(0.0, 1.0);
    // Dùng một lớp để mờ cả chữ mà không phải dựng lại TextPaint mỗi frame.
    canvas.saveLayer(
      null,
      Paint()..color = Color.fromARGB((255 * fade).round(), 255, 255, 255),
    );
    _painter.render(canvas, _text, Vector2.zero(), anchor: Anchor.center);
    canvas.restore();
  }
}
