import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Thanh trên của các màn con: tên màn trên nền mực, tiền bên phải.
class ScreenTitleBar extends StatelessWidget {
  const ScreenTitleBar(this.title, {this.trailing = const [], super.key});

  final String title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: top + 66,
      child: Stack(
        children: [
          Positioned.fill(
            right: null,
            child: CustomPaint(
              size: Size(210, top + 66),
              painter: _TitlePainter(top),
            ),
          ),
          Positioned(
            left: 16,
            right: 8,
            top: top + 4,
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        style: AppTextStyles.display(
                          29,
                          color: AppColors.textOnDark,
                        ).copyWith(shadows: AppTextStyles.inkOutline),
                      ),
                    ),
                  ),
                ),
                for (final widget in trailing)
                  Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: widget,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TitlePainter extends CustomPainter {
  const _TitlePainter(this.top);

  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = Path()
      ..moveTo(0, -top)
      // Kéo nét cong lên hết phần tai thỏ thay vì cắt thẳng.
      ..lineTo(206 + top, -top)
      ..quadraticBezierTo(206 + top * 0.6, -top * 0.4, 206, 0)
      ..quadraticBezierTo(176, 20, 150, 44)
      ..quadraticBezierTo(124, 68, 60, 62)
      ..quadraticBezierTo(26, 66, 0, 60)
      ..close();
    final inner = Path()
      ..moveTo(190 + top, -top)
      ..quadraticBezierTo(190 + top * 0.6, -top * 0.4, 190, 0)
      ..quadraticBezierTo(160, 16, 138, 38)
      ..quadraticBezierTo(116, 60, 56, 54)
      ..quadraticBezierTo(24, 58, 0, 52);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas
      ..translate(0, top)
      ..drawPath(shape, Paint()..color = AppColors.deepTeal)
      ..drawPath(shape, stroke..color = AppColors.gold)
      ..drawPath(inner, stroke..color = AppColors.tealLine);
  }

  @override
  bool shouldRepaint(_TitlePainter oldDelegate) => oldDelegate.top != top;
}
