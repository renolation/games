import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Tấm giấy cũ có viền và hoa văn bốn góc, là nền của hầu hết nội dung.
class PaperPanel extends StatelessWidget {
  const PaperPanel({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.width,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double? width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _PaperPainter(),
    child: SizedBox(
      width: width,
      child: Padding(
        padding: padding,
        // Chữ trên giấy luôn là mực đậm, trừ khi nơi gọi tự chọn màu.
        child: DefaultTextStyle.merge(style: AppTextStyles.body, child: child),
      ),
    ),
  );
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.paper, AppColors.paperDark],
        ).createShader(rect),
    );
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawRect(
        rect.deflate(3.5),
        line
          ..color = AppColors.paperEdge
          ..strokeWidth = 3,
      )
      ..drawRect(
        rect.deflate(1),
        line
          ..color = AppColors.ink
          ..strokeWidth = 2,
      );

    final corner = Path()
      ..moveTo(22, 6)
      ..lineTo(6, 6)
      ..lineTo(6, 22)
      ..addRect(const Rect.fromLTWH(11, 11, 8, 8));
    line
      ..color = AppColors.paperOrnament
      ..strokeWidth = 1.8;
    for (final (x, y) in const [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(x > 0 ? 0 : size.width, y > 0 ? 0 : size.height)
        ..scale(x, y)
        ..drawPath(corner, line)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => false;
}
