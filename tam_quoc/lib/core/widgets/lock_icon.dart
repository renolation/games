import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';

class LockIcon extends StatelessWidget {
  const LockIcon({this.size = 26, super.key});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _LockPainter());
}

class _LockPainter extends CustomPainter {
  const _LockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final arch = Path()
      ..moveTo(14, 22)
      ..relativeLineTo(0, -7)
      ..relativeQuadraticBezierTo(0, -10, 10, -10)
      ..relativeQuadraticBezierTo(10, 0, 10, 10)
      ..relativeLineTo(0, 7);
    const body = Rect.fromLTWH(9, 21, 30, 21);
    final stroke = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        arch,
        stroke
          ..color = AppColors.ink
          ..strokeWidth = 7,
      )
      ..drawPath(
        arch,
        stroke
          ..color = const Color(0xFFC9D0CB)
          ..strokeWidth = 3,
      )
      ..drawRect(body, Paint()..color = const Color(0xFFB98A3E))
      ..drawRect(
        body,
        stroke
          ..color = AppColors.ink
          ..strokeWidth = 2.5,
      )
      ..drawCircle(const Offset(24, 31), 4, Paint()..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(_LockPainter oldDelegate) => false;
}
