import 'package:flutter/rendering.dart';

import '../constants/app_colors.dart';

/// Dải sóng mực viền vàng ở mép trên và mép dưới màn hình.
class WavePainter extends CustomPainter {
  const WavePainter({this.isFlipped = false});

  /// Lật dọc để dùng cho mép trên.
  final bool isFlipped;

  @override
  void paint(Canvas canvas, Size size) {
    if (isFlipped) {
      canvas
        ..translate(0, size.height)
        ..scale(1, -1);
    }
    canvas.scale(size.width / 390, 1);
    final edge = _crest(14, 0, 12, 10, 12, 8);
    final body = Path.from(edge)
      ..lineTo(390, size.height)
      ..lineTo(0, size.height)
      ..close();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas
      ..drawPath(body, Paint()..color = AppColors.deepTeal)
      ..drawPath(edge, stroke..color = AppColors.gold)
      ..drawPath(
        _crest(24, 10, 22, 20, 22, 18),
        stroke..color = AppColors.tealLine,
      );
  }

  static Path _crest(
    double start,
    double control,
    double a,
    double b,
    double c,
    double end,
  ) => Path()
    ..moveTo(0, start)
    ..quadraticBezierTo(50, control, 98, a)
    ..quadraticBezierTo(146, 2 * a - control, 196, b)
    ..quadraticBezierTo(246, 2 * b - (2 * a - control), 294, c)
    ..quadraticBezierTo(342, 2 * c - (2 * b - (2 * a - control)), 390, end);

  @override
  bool shouldRepaint(WavePainter oldDelegate) =>
      oldDelegate.isFlipped != isFlipped;
}
