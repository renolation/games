import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';

/// Vòng đỏ báo chỗ trùm sắp dậm xuống. Nằm dưới quái và người chơi.
class SlamWarning extends Component {
  SlamWarning(this._center) : super(priority: -1);

  static const _color = Color(0xFFFF3B5C);
  static const _dash = 10.0;
  static const _gap = 7.0;

  static final _fill = Paint()..color = _color.withValues(alpha: 0.16);
  static final _line = Paint()
    ..color = _color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  final Offset _center;

  @override
  void render(Canvas canvas) {
    const radius = Balance.bossSlamRadius;
    canvas.drawCircle(_center, radius, _fill);
    final rect = Rect.fromCircle(center: _center, radius: radius);
    final count = (2 * pi * radius / (_dash + _gap)).round();
    for (var i = 0; i < count; i++) {
      canvas.drawArc(rect, 2 * pi * i / count, _dash / radius, false, _line);
    }
  }
}
