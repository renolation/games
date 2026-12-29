import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../core/drawing/ink/ink_math.dart';

/// Hiệu ứng vẽ một lần rồi tự biến mất. [draw] nhận số giây đã trôi qua.
class TimedEffect extends Component {
  TimedEffect({
    required this.duration,
    required this.draw,
    this.delay = 0,
    super.priority = EffectLayer.front,
  });

  final double duration;
  final double delay;
  final void Function(InkCanvas canvas, double time) draw;
  double _time = 0;

  @override
  void update(double dt) {
    _time += dt;
    if (_time >= delay + duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (_time >= delay) draw(InkCanvas(canvas), _time - delay);
  }
}

/// Thứ tự lớp trong trận. Tướng xếp theo chiều dọc, từ [units] trở đi.
abstract final class EffectLayer {
  static const ground = 10;
  static const units = 100;
  static const front = 2000;
  static const text = 3000;
}

/// Phủ tối nền lúc tung ultimate, để tướng và hiệu ứng nổi lên.
class DimLayer extends Component {
  DimLayer() : super(priority: EffectLayer.ground - 1);

  double strength = 0;

  @override
  void render(Canvas canvas) {
    if (strength <= 0) return;
    canvas.drawRect(
      const Rect.fromLTRB(-400, -600, 800, 1500),
      Paint()
        ..color = const Color(0xFF031012).withValues(alpha: clamp01(strength)),
    );
  }
}
