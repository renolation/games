import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../../../../../core/constants/app_colors.dart';

/// Cần ảo "nổi": phủ kín viewport nên nhận chạm ở bất kỳ đâu. Chạm xuống thì
/// cần hiện ngay tại điểm chạm, kéo để lái; thả ra thì tắt. Khi rảnh hiện mờ ở
/// góc phải dưới để gợi ý. Chỉ theo một ngón (ngón chạm trước), bỏ qua ngón sau.
class FloatingJoystick extends PositionComponent with DragCallbacks {
  FloatingJoystick({required this.bottomInset});

  static const double baseRadius = 57;
  static const double knobRadius = 24;

  /// Phần đáy màn hình nên chừa ra để ngón tay không che người chơi.
  final double bottomInset;

  int? _pointerId;
  final Vector2 _origin = Vector2.zero();

  /// Lệch của knob so với tâm, đã kẹp trong [baseRadius].
  final Vector2 _knob = Vector2.zero();

  /// Hướng đang lái, độ dài 0..1.
  final Vector2 _direction = Vector2.zero();

  bool get _isActive => _pointerId != null;

  /// Tâm gợi ý khi rảnh, nằm ở góc phải dưới.
  Vector2 get _idleCenter =>
      Vector2(size.x - baseRadius - 28, size.y - baseRadius - bottomInset - 24);

  /// Phần đáy nên chừa để camera lùi xuống cho người chơi không bị ngón che.
  double get coveredHeight => baseRadius * 2 + bottomInset + 24;

  /// Ghi hướng đang lái vào [out].
  void readDirection(Vector2 out) => out.setFrom(_direction);

  // Phủ kín viewport: luôn nhận chạm, không chỉ trong hình tròn.
  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onParentResize(Vector2 maxSize) {
    super.onParentResize(maxSize);
    size.setFrom(maxSize);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_pointerId != null) return;
    _pointerId = event.pointerId;
    _origin.setFrom(event.localPosition);
    _knob.setZero();
    _direction.setZero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (event.pointerId != _pointerId) return;
    final delta = event.localEndPosition - _origin;
    if (delta.length > baseRadius) delta.scaleTo(baseRadius);
    _knob.setFrom(delta);
    _direction
      ..setFrom(delta)
      ..scale(1 / baseRadius);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId != _pointerId) return;
    _pointerId = null;
    _knob.setZero();
    _direction.setZero();
  }

  @override
  void render(Canvas canvas) {
    final center = _isActive ? _origin : _idleCenter;
    final ring = Paint()
      ..color = AppColors.joystick.withValues(alpha: _isActive ? 0.9 : 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final knob = Paint()
      ..color = AppColors.joystick.withValues(alpha: _isActive ? 1 : 0.35);
    canvas.drawCircle(center.toOffset(), baseRadius, ring);
    canvas.drawCircle((center + _knob).toOffset(), knobRadius, knob);
  }
}
