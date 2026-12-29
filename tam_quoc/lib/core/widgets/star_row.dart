import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';

/// Số sao của tướng, vẽ thành đốm lửa như trên canvas.
class StarRow extends StatelessWidget {
  const StarRow(this.count, {this.size = 12, super.key});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppStrings.stars(count),
    child: CustomPaint(
      size: Size(size * count, size),
      painter: _StarPainter(count),
    ),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.count);

  final int count;

  static final _flame = Path()
    ..moveTo(12, 1)
    ..quadraticBezierTo(20, 9, 18, 16)
    ..quadraticBezierTo(16, 23, 12, 23)
    ..quadraticBezierTo(8, 23, 6, 16)
    ..quadraticBezierTo(4, 9, 12, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = AppColors.star;
    final line = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.scale(size.height / 24);
    for (var i = 0; i < count; i++) {
      canvas
        ..drawPath(_flame, fill)
        ..drawPath(_flame, line)
        ..translate(24, 0);
    }
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.count != count;
}
