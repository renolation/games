import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../domain/entities/tutorial_script.dart';

/// Phần tối, chỗ sáng, ngón tay, lời của Gia Cát Lượng và nút Bỏ qua.
class CoachOverlay extends StatelessWidget {
  const CoachOverlay({
    required this.hole,
    required this.step,
    required this.time,
    required this.onSkip,
    super.key,
  });

  final Rect hole;
  final TutorialStep step;

  /// Giây, để ngón tay nhún.
  final double time;
  final VoidCallback onSkip;

  /// Khung chỗ sáng, để kiểm thử tìm được khi màn hình bị co giãn.
  static const holeKey = Key('coach.hole');

  static const _speechHeight = 128.0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final light = hole.inflate(5);
    // Lời nằm phía còn nhiều chỗ hơn, sát chỗ sáng để mắt không phải tìm.
    final isBelow = light.center.dy < size.height * 0.52;
    final speechTop = isBelow
        ? min(
            light.bottom + 76,
            size.height - padding.bottom - _speechHeight - 12,
          )
        : max(light.top - _speechHeight - 34, padding.top + 60);
    // Lớp phủ nằm ngoài mọi màn nên phải tự có kiểu chữ gốc.
    return DefaultTextStyle(
      style: AppTextStyles.body,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _HoleBarrier(
            hole: step.isInfo ? null : light,
            child: CustomPaint(painter: _DimPainter(light)),
          ),
          Positioned.fromRect(
            key: holeKey,
            rect: hole,
            child: const IgnorePointer(child: SizedBox.expand()),
          ),
          if (!step.isInfo) CoachFinger(light, bob: sin(time * 5) * 5),
          Positioned(
            left: 4,
            right: 8,
            top: speechTop,
            child: IgnorePointer(child: _Speech(step)),
          ),
          Positioned(
            right: 8,
            top: padding.top + 8,
            child: GameTap(
              onTap: onSkip,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.deepTeal,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.gold, width: 2),
                ),
                child: Text(
                  AppStrings.skip,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textOnDark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Speech extends StatelessWidget {
  const _Speech(this.step);

  final TutorialStep step;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: CoachOverlay._speechHeight,
    child: Stack(
      children: [
        const Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 104,
          child: HeroFigure('gia_cat_luong', HeroRole.strategist),
        ),
        Positioned(
          left: 92,
          right: 0,
          top: 6,
          bottom: 6,
          child: PaperPanel(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Né hoa văn ở góc giấy.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.guideName,
                        style: AppTextStyles.display(19, color: AppColors.red),
                      ),
                      Text(
                        step.label,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: 246,
                      child: Text(
                        step.text,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 17.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ),
                ),
                // Bước chỉ để đọc không có ngón tay, phải nói cách đi tiếp.
                if (step.isInfo)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Text(
                        AppStrings.tapToContinue,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.red,
                          fontSize: 15,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Ngón tay chỉ vào góc dưới của [target], né mép màn.
class CoachFinger extends StatelessWidget {
  const CoachFinger(this.target, {required this.bob, super.key});

  final Rect target;
  final double bob;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Stack(
      children: [
        Positioned(
          left: min(target.right - 30, size.width - 56),
          top: min(target.bottom - 16, size.height - 66) + bob,
          child: const IgnorePointer(
            child: CustomPaint(size: Size(52, 60), painter: _FingerPainter()),
          ),
        ),
      ],
    );
  }
}

class _FingerPainter extends CustomPainter {
  const _FingerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Path()
      ..moveTo(20, 4)
      ..quadraticBezierTo(26, 4, 26, 11)
      ..lineTo(26, 28)
      ..lineTo(30, 27)
      ..quadraticBezierTo(35, 26, 37, 30)
      ..quadraticBezierTo(42, 28, 45, 33)
      ..quadraticBezierTo(50, 33, 50, 39)
      ..lineTo(50, 47)
      ..quadraticBezierTo(50, 58, 38, 58)
      ..lineTo(24, 58)
      ..quadraticBezierTo(18, 58, 15, 52)
      ..lineTo(4, 34)
      ..quadraticBezierTo(2, 29, 6, 27)
      ..quadraticBezierTo(10, 26, 13, 30)
      ..lineTo(14, 32)
      ..lineTo(14, 11)
      ..quadraticBezierTo(14, 4, 20, 4)
      ..close();
    final line = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(hand, Paint()..color = AppColors.textOnDark)
      ..drawPath(hand, line)
      ..drawLine(const Offset(26, 28), const Offset(26, 37), line)
      ..drawLine(const Offset(37, 30), const Offset(37, 37), line);
  }

  @override
  bool shouldRepaint(_FingerPainter oldDelegate) => false;
}

class _DimPainter extends CustomPainter {
  const _DimPainter(this.hole);

  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final light = RRect.fromRectAndRadius(hole, const Radius.circular(12));
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(light),
        Paint()..color = const Color(0xAD0A0E10),
      )
      ..drawRRect(
        light,
        Paint()
          ..color = const Color(0xFFFFD98A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
  }

  @override
  bool shouldRepaint(_DimPainter oldDelegate) => oldDelegate.hole != hole;
}

/// Chặn mọi cú chạm ngoài [hole]; trong [hole] thì để lọt xuống nút thật.
class _HoleBarrier extends SingleChildRenderObjectWidget {
  const _HoleBarrier({required this.hole, required super.child});

  final Rect? hole;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHoleBarrier(hole);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHoleBarrier renderObject,
  ) => renderObject.hole = hole;
}

class _RenderHoleBarrier extends RenderProxyBox {
  _RenderHoleBarrier(this.hole);

  Rect? hole;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hole?.contains(position) ?? false) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
