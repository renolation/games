import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/rig/anim_spec.dart';

/// Hiệu ứng lên cấp: vòng sáng vàng lan ra, cánh sen hồng và lá xanh/vàng bay
/// toả quanh người chơi rồi mờ dần. Chỉ để nhìn.
class LevelUpBurst extends Component {
  LevelUpBurst({required Vector2 center}) : _center = center.toOffset();

  static final _petalPath = Path()
    ..moveTo(0, -11)
    ..quadraticBezierTo(5, -5, 3, 0)
    ..quadraticBezierTo(0, 2, -3, 0)
    ..quadraticBezierTo(-5, -5, 0, -11)
    ..close();
  static final _leafPath = Path()
    ..moveTo(0, -8)
    ..quadraticBezierTo(4, 0, 0, 8)
    ..quadraticBezierTo(-4, 0, 0, -8)
    ..close();

  static const _petalColor = Color(0xFFF9A8D4); // hồng sen
  static const _leafColors = [Color(0xFF4ADE80), Color(0xFFFFD60A)];
  static const _ringColor = Color(0xFFFFD60A);

  final Offset _center;
  final _fill = Paint();
  final _ring = Paint()..style = PaintingStyle.stroke;

  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= AnimSpec.levelUpTime) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final t = (_age / AnimSpec.levelUpTime).clamp(0.0, 1.0);
    final fade = 1 - t;
    final out = 1 - (1 - t) * (1 - t); // easeOut cho quãng bay ra

    _ring
      ..color = _ringColor.withValues(alpha: fade * 0.6)
      ..strokeWidth = 2 + 3 * fade;
    canvas.drawCircle(_center, 14 + out * 46, _ring);

    for (var i = 0; i < AnimSpec.levelUpPetals; i++) {
      final angle = i * 2 * pi / AnimSpec.levelUpPetals;
      _drawFlyer(
        canvas,
        _petalPath,
        _petalColor.withValues(alpha: fade),
        angle,
        distance: 12 + out * 44,
        lift: out * 12,
        rotation: angle + pi / 2,
        scale: 0.6 + out * 0.7,
      );
    }
    for (var i = 0; i < AnimSpec.levelUpLeaves; i++) {
      final angle = (i + 0.5) * 2 * pi / AnimSpec.levelUpLeaves;
      _drawFlyer(
        canvas,
        _leafPath,
        _leafColors[i % _leafColors.length].withValues(alpha: fade),
        angle,
        distance: 10 + out * 52,
        lift: out * 6 - out * out * 10, // bay lên rồi rơi nhẹ
        rotation: angle + _age * 6,
        scale: 0.5 + out * 0.6,
      );
    }
  }

  void _drawFlyer(
    Canvas canvas,
    Path path,
    Color color,
    double angle, {
    required double distance,
    required double lift,
    required double rotation,
    required double scale,
  }) {
    _fill.color = color;
    canvas
      ..save()
      ..translate(
        _center.dx + cos(angle) * distance,
        _center.dy + sin(angle) * distance - lift,
      )
      ..rotate(rotation)
      ..scale(scale)
      ..drawPath(path, _fill)
      ..restore();
  }
}
