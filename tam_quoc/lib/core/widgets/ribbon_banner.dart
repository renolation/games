import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Dải lụa lớn vắt ngang màn với một dòng chữ: thắng, thua, lên cấp.
class RibbonBanner extends StatelessWidget {
  const RibbonBanner(this.text, {this.isBright = true, super.key});

  final String text;

  /// Đỏ khi có tin vui, xám khi thua.
  final bool isBright;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 190,
    width: double.infinity,
    child: CustomPaint(
      painter: _RibbonPainter(isBright: isBright),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 34, 14, 44),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: AppTextStyles.display(
                64,
                color: isBright
                    ? AppColors.textSelected
                    : const Color(0xFFDDE3E4),
              ).copyWith(shadows: AppTextStyles.inkOutline),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({required this.isBright});

  final bool isBright;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 390, 1);
    final band = Path()
      ..moveTo(-10, 90)
      ..quadraticBezierTo(70, 10, 200, 36)
      ..quadraticBezierTo(330, 62, 400, 10)
      ..lineTo(400, 100)
      ..quadraticBezierTo(300, 90, 210, 120)
      ..quadraticBezierTo(120, 150, -10, 176)
      ..close();
    final line = Path()
      ..moveTo(-10, 104)
      ..quadraticBezierTo(80, 30, 200, 52)
      ..quadraticBezierTo(320, 74, 400, 28);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas
      ..drawPath(
        band,
        Paint()..color = isBright ? AppColors.ribbon : const Color(0xFF2F3A44),
      )
      ..drawPath(band, stroke..color = AppColors.ink)
      ..drawPath(
        line,
        stroke..color = isBright ? AppColors.gold : const Color(0xFF8D9AA2),
      );
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) =>
      oldDelegate.isBright != isBright;
}
