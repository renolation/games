import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import 'game_tap.dart';
import 'wave_painter.dart';

/// Thanh dưới của các màn con: mũi tên quay lại bên trái, nút bên phải.
class BackFooter extends StatelessWidget {
  const BackFooter({
    this.actions = const [],
    this.onBack,
    this.gap = 10,
    super.key,
  });

  final List<Widget> actions;
  final double gap;

  /// Mặc định là đóng màn hiện tại.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SizedBox(
      height: 76 + bottom,
      child: CustomPaint(
        painter: const WavePainter(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 14, 14, bottom),
          child: Row(
            children: [
              GameTap(
                onTap: onBack ?? () => Navigator.maybePop(context),
                label: AppStrings.back,
                child: const SizedBox(
                  width: 76,
                  height: 48,
                  child: CustomPaint(painter: _BackArrowPainter()),
                ),
              ),
              const Spacer(),
              for (final action in actions)
                Padding(
                  padding: EdgeInsets.only(left: gap),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mũi tên như một nét bút lông.
class _BackArrowPainter extends CustomPainter {
  const _BackArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final arrow = Path()
      ..moveTo(2, 18)
      ..quadraticBezierTo(16, 8, 26, 3)
      ..lineTo(23, 12)
      ..quadraticBezierTo(48, 9, 64, 15)
      ..quadraticBezierTo(50, 18, 24, 22)
      ..lineTo(28, 31)
      ..quadraticBezierTo(14, 26, 2, 18)
      ..close();
    canvas
      ..translate(0, (size.height - 34) / 2)
      ..drawPath(arrow, Paint()..color = AppColors.gold)
      ..drawPath(
        arrow,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_BackArrowPainter oldDelegate) => false;
}
