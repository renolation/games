import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// Vệt đỏ báo đường Xe Buýt Số 0 sắp lao qua. Nằm dưới quái và người chơi.
class ChargeWarning extends Component {
  ChargeWarning({
    required Vector2 start,
    required Vector2 direction,
    required this.length,
    required this.width,
  }) : _start = start.toOffset(),
       _angle = atan2(direction.y, direction.x),
       super(priority: -1);

  static const _color = Color(0xFFFF3B5C);
  static final _fill = Paint()..color = _color.withValues(alpha: 0.16);
  static final _line = Paint()
    ..color = _color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  final Offset _start;
  final double _angle;
  final double length;
  final double width;

  @override
  void render(Canvas canvas) {
    canvas
      ..save()
      ..translate(_start.dx, _start.dy)
      ..rotate(_angle);
    // Dải chạy dọc trục x, rộng [width], từ gốc tới hết [length].
    final rect = Rect.fromLTWH(0, -width / 2, length, width);
    canvas
      ..drawRect(rect, _fill)
      ..drawRect(rect, _line)
      ..restore();
  }
}
