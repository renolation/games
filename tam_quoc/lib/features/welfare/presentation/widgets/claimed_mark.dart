import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';

/// Dấu tích bằng một nét bút, đặt lên ô quà đã nhận.
class ClaimedMark extends StatelessWidget {
  const ClaimedMark({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _MarkPainter());
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 48)
      ..drawPath(
        Path()
          ..moveTo(8, 25)
          ..lineTo(19, 37)
          ..lineTo(41, 10),
        Paint()
          ..color = AppColors.good
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
