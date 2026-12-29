import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../core/constants/app_layout.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../core/drawing/ink/ink_math.dart';

/// Dải cắt ngang màn hình có mặt tướng và tên ultimate, dùng cho tướng chưa có
/// đoạn diễn riêng.
class UltimateBanner extends Component {
  UltimateBanner({
    required this.face,
    required String title,
    required this.color,
    required this.isEnemy,
  }) : _title = InkText(
         title,
         style: AppTextStyles.display(_titleSize),
         outlines: const [(9, Color(0xFF14100C))],
         gradient: const [
           Color(0xFFFFFEF0),
           Color(0xFFFFE48F),
           Color(0xFFE39A2E),
         ],
       );

  final Image face;
  final Color color;
  final bool isEnemy;
  final InkText _title;

  static const _duration = 1.0;
  static const _titleSize = 36.0;
  static const _width = AppLayout.width;
  static const _top = 190.0;
  static const _height = 124.0;

  double _time = 0;

  @override
  void update(double dt) {
    _time += dt;
    if (_time >= _duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final c = InkCanvas(canvas);
    final open = easeOutStrong(progress(_time, 0, 0.22));
    final close = easeIn(progress(_time, _duration - 0.18, _duration));
    final half = _height / 2 * open * (1 - close);
    if (half < 1) return;
    const middle = _top + _height / 2;
    final slope = isEnemy ? -14.0 : 14.0;
    final band = Path()
      ..moveTo(-10, middle - half + slope)
      ..lineTo(_width + 10, middle - half - slope)
      ..lineTo(_width + 10, middle + half - slope)
      ..lineTo(-10, middle + half + slope)
      ..close();
    final side = isEnemy ? -1.0 : 1.0;
    final slide = lerp(-24, 0, open) + _time * 14;
    c
      ..save()
      ..canvas.clipPath(band);
    c
      ..rectShader(
        const Rect.fromLTRB(-10, _top - 30, _width + 10, _top + _height + 30),
        linearShader(Offset.zero, const Offset(_width, 0), [
          color,
          Color.lerp(color, const Color(0xFF0A1212), 0.75)!,
          color,
        ]),
      )
      ..scoped(() {
        c
          ..translate(Offset(isEnemy ? _width - 84 : 84, middle + 6))
          ..scale(side, 1)
          ..image(
            face,
            Rect.fromCenter(center: Offset(slide, 0), width: 176, height: 176),
          );
      })
      ..scoped(() {
        const room = _width - 176;
        c
          ..translate(
            Offset(
              (isEnemy ? room / 2 : _width - room / 2) - slide * side,
              middle + 12,
            ),
          )
          ..scale(min(1, (room - 36) / _title.width));
        _title.paintCentered(canvas, Offset.zero);
      })
      ..restore()
      ..stroke(band, 7, const Color(0xFF5A2F0E))
      ..stroke(band, 3, const Color(0xFFF0C564));
  }

  @override
  void onRemove() {
    _title.dispose();
    super.onRemove();
  }
}
