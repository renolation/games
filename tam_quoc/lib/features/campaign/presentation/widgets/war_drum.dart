import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';

/// Trống trận: nút chính của màn bản đồ.
class WarDrum extends StatelessWidget {
  const WarDrum({required this.onTap, required this.label, super.key});

  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: label,
    child: SizedBox(
      width: 152,
      height: 152,
      child: CustomPaint(
        painter: const _DrumPainter(),
        child: Align(
          alignment: const Alignment(0, -0.18),
          child: Text(
            AppStrings.challenge,
            textAlign: TextAlign.center,
            style: AppTextStyles.display(
              27,
              color: const Color(0xFF7D1F16),
            ).copyWith(height: 1.02),
          ),
        ),
      ),
    ),
  );
}

class _DrumPainter extends CustomPainter {
  const _DrumPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 152);
    final stand = Path()
      ..moveTo(30, 150)
      ..lineTo(48, 112)
      ..lineTo(104, 112)
      ..lineTo(122, 150);
    const center = Offset(76, 66);
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        stand,
        line
          ..color = AppColors.ink
          ..strokeWidth = 11,
      )
      ..drawPath(
        stand,
        line
          ..color = const Color(0xFF8A5A32)
          ..strokeWidth = 7,
      )
      ..drawCircle(center, 62, Paint()..color = AppColors.ribbon)
      ..drawCircle(
        center,
        62,
        line
          ..color = AppColors.ink
          ..strokeWidth = 3,
      );
    final nail = Paint()..color = AppColors.gold;
    for (var i = 0; i < 32; i++) {
      final angle = i * pi / 16;
      canvas.drawCircle(
        center + Offset(cos(angle), sin(angle)) * 55,
        2.2,
        nail,
      );
    }
    canvas
      ..drawCircle(center, 48, Paint()..color = const Color(0xFFEBD9A6))
      ..drawCircle(
        center,
        48,
        line
          ..color = AppColors.ink
          ..strokeWidth = 2.5,
      )
      ..drawCircle(
        center,
        40,
        line
          ..color = AppColors.red
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_DrumPainter oldDelegate) => false;
}
