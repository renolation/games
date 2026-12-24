import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// Vệt hình tan dần của đòn đánh tức thời. Chỉ để nhìn; sát thương đã tính lúc
/// ra đòn.
abstract class AttackEffect extends Component {
  static const _lifetime = 0.16;

  double _age = 0;

  double get fade => max(0, 1 - _age / _lifetime);

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= _lifetime) removeFromParent();
  }
}

/// Tia sét gấp khúc đi qua các điểm trúng.
class LightningEffect extends AttackEffect {
  LightningEffect(List<Vector2> points) : _path = _jagged(points);

  static const _core = Color(0xFFFDE047);
  static const _glow = Color(0xFF7C3AED);

  final Path _path;
  final _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.bevel;

  static Path _jagged(List<Vector2> points) {
    final path = Path()..moveTo(points.first.x, points.first.y);
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final step = points[i] - from;
      // Lệch vuông góc với đường nối để ra dáng tia sét.
      final side = Vector2(-step.y, step.x)..scale(0.12);
      final first = from + step * 0.35 + side;
      final second = from + step * 0.65 - side;
      path
        ..lineTo(first.x, first.y)
        ..lineTo(second.x, second.y)
        ..lineTo(points[i].x, points[i].y);
    }
    return path;
  }

  @override
  void render(Canvas canvas) {
    _paint
      ..color = _glow.withValues(alpha: fade * 0.7)
      ..strokeWidth = 7;
    canvas.drawPath(_path, _paint);
    _paint
      ..color = _core.withValues(alpha: fade)
      ..strokeWidth = 2.5;
    canvas.drawPath(_path, _paint);
  }
}

/// Vệt quét hình cung của vũ khí Chém.
class SlashEffect extends AttackEffect {
  SlashEffect({
    required Vector2 center,
    required double angle,
    required double halfAngle,
    required double radius,
  }) : _rect = Rect.fromCircle(center: center.toOffset(), radius: radius),
       _start = angle - halfAngle,
       _sweep = halfAngle * 2;

  final Rect _rect;
  final double _start;
  final double _sweep;
  final _paint = Paint();

  @override
  void render(Canvas canvas) {
    _paint.color = const Color(0xFFE2E8F0).withValues(alpha: fade * 0.35);
    canvas.drawArc(_rect, _start, _sweep, true, _paint);
  }
}
