import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/tower.dart';

/// Sáu tầng quanh chỗ đang đứng, tầng trên cùng hẹp nhất.
class TowerView extends StatelessWidget {
  const TowerView({required this.highest, required this.climber, super.key});

  final int highest;

  /// Tướng đứng cạnh tầng đang đánh.
  final Widget? climber;

  static const _shown = 6;

  /// Đang đánh tầng thứ ba từ dưới lên, còn thấy vài tầng phía trước.
  static const _below = 2;

  @override
  Widget build(BuildContext context) {
    final bottom = (highest + 1 - _below).clamp(
      1,
      TowerRules.floors - _shown + 1,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxHeight / _shown).clamp(40.0, 64.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            for (var floor = bottom + _shown - 1; floor >= bottom; floor--)
              _Floor(
                floor: floor,
                highest: highest,
                width: 254 - (floor - bottom) * 21,
                height: height,
                climber: floor == highest + 1 ? climber : null,
              ),
          ],
        );
      },
    );
  }
}

class _Floor extends StatelessWidget {
  const _Floor({
    required this.floor,
    required this.highest,
    required this.width,
    required this.height,
    required this.climber,
  });

  final int floor;
  final int highest;
  final double width;
  final double height;
  final Widget? climber;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        CustomPaint(
          size: Size(width + 32, height),
          painter: _FloorPainter(
            isPassed: floor <= highest,
            isCurrent: floor == highest + 1,
          ),
        ),
        Positioned(
          bottom: 4,
          child: Text(
            AppStrings.towerFloor(floor),
            style: AppTextStyles.display(21),
          ),
        ),
        if (climber case final climber?)
          Positioned(right: 14, bottom: 0, height: height + 26, child: climber),
      ],
    ),
  );
}

class _FloorPainter extends CustomPainter {
  const _FloorPainter({required this.isPassed, required this.isCurrent});

  final bool isPassed;
  final bool isCurrent;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final isLit = isPassed || isCurrent;
    final (roof, wall) = isCurrent
        ? (AppColors.red, const Color(0xFFE8C98A))
        : isPassed
        ? (const Color(0xFF33607A), const Color(0xFFD8C9A0))
        : (const Color(0xFF4B5257), const Color(0xFF7F8078));
    final eaves = size.height * 0.31;
    final body = Rect.fromLTRB(16, eaves, size.width - 16, size.height);
    final top = Path()
      ..moveTo(0, eaves)
      ..lineTo(24, 0)
      ..lineTo(size.width - 24, 0)
      ..lineTo(size.width, eaves)
      ..close();
    final window = Paint()
      ..color = isLit ? AppColors.star : const Color(0xFF3B3B38);
    canvas
      ..drawRect(body, Paint()..color = wall)
      ..drawRect(body, line)
      ..drawPath(top, Paint()..color = roof)
      ..drawPath(top, line);
    for (final x in [body.left + 14, body.right - 34]) {
      final pane = Rect.fromLTWH(x, eaves + 9, 20, body.height - 19);
      canvas
        ..drawRect(pane, window)
        ..drawRect(pane, line);
    }
  }

  @override
  bool shouldRepaint(_FloorPainter old) =>
      old.isPassed != isPassed || old.isCurrent != isCurrent;
}
