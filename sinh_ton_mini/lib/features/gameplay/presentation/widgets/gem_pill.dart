import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';

/// Số ngọc đang có.
class GemPill extends StatelessWidget {
  const GemPill(this.amount, {this.fontSize = 15, super.key});

  final int amount;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.gems(amount),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(fontSize),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: fontSize * 0.7,
              vertical: fontSize * 0.3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(size: Size(fontSize, 18), painter: _GemPainter()),
                const SizedBox(width: 6),
                Text(
                  formatThousands(amount),
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addPolygon([
        size.topCenter(Offset.zero),
        size.centerRight(Offset.zero),
        size.bottomCenter(Offset.zero),
        size.centerLeft(Offset.zero),
      ], true);
    canvas.drawPath(path, Paint()..color = AppColors.xp);
  }

  @override
  bool shouldRepaint(_GemPainter old) => false;
}
