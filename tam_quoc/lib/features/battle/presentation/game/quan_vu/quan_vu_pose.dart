import 'dart:math';
import 'dart:ui';

import '../../../../../core/drawing/ink/ink_math.dart' as ink;

/// Tư thế của Quan Vũ ở một thời điểm. Gốc tọa độ ở mặt đất dưới chân, quay mặt
/// sang phải, cao chừng 170 điểm trước khi thu nhỏ vào trận.
class QuanVuPose {
  const QuanVuPose({
    this.x = 0,
    this.y = 0,
    this.crouch = 3,
    this.lean = 0.02,
    this.head = 0,
    this.backFoot = const Offset(-20, 0),
    this.frontFoot = const Offset(22, 0),
    this.grip = const Offset(20, -112),
    this.blade = -1.12,
    this.glow = 0,
    this.sweep = 0,
  });

  /// Quãng lao tới và độ cao khi nhảy, tính theo tọa độ của trận.
  final double x;
  final double y;

  final double crouch;
  final double lean;
  final double head;
  final Offset backFoot;
  final Offset frontFoot;

  /// Chỗ tay nắm cán đao và góc của đao.
  final Offset grip;
  final double blade;

  final double glow;

  /// Tốc độ ngang từ -1 tới 1: áo choàng và râu bạt ngược theo.
  final double sweep;

  QuanVuPose copyWith({
    double? x,
    double? y,
    double? crouch,
    double? lean,
    double? head,
    Offset? backFoot,
    Offset? frontFoot,
    Offset? grip,
    double? blade,
    double? glow,
    double? sweep,
  }) => QuanVuPose(
    x: x ?? this.x,
    y: y ?? this.y,
    crouch: crouch ?? this.crouch,
    lean: lean ?? this.lean,
    head: head ?? this.head,
    backFoot: backFoot ?? this.backFoot,
    frontFoot: frontFoot ?? this.frontFoot,
    grip: grip ?? this.grip,
    blade: blade ?? this.blade,
    glow: glow ?? this.glow,
    sweep: sweep ?? this.sweep,
  );

  static QuanVuPose lerp(QuanVuPose a, QuanVuPose b, double k) => QuanVuPose(
    x: ink.lerp(a.x, b.x, k),
    y: ink.lerp(a.y, b.y, k),
    crouch: ink.lerp(a.crouch, b.crouch, k),
    lean: ink.lerp(a.lean, b.lean, k),
    head: ink.lerp(a.head, b.head, k),
    backFoot: Offset.lerp(a.backFoot, b.backFoot, k)!,
    frontFoot: Offset.lerp(a.frontFoot, b.frontFoot, k)!,
    grip: Offset.lerp(a.grip, b.grip, k)!,
    blade: ink.lerp(a.blade, b.blade, k),
    glow: ink.lerp(a.glow, b.glow, k),
  );
}

/// Chuỗi tư thế chính; [curve] là cách đi từ khung trước tới khung này.
class PoseTrack {
  const PoseTrack(this._keys);

  final List<(double time, QuanVuPose pose, double Function(double) curve)>
  _keys;

  double get duration => _keys.last.$1;

  QuanVuPose _at(double time) {
    for (var i = 1; i < _keys.length; i++) {
      final (end, pose, curve) = _keys[i];
      if (time > end) continue;
      final (start, previous, _) = _keys[i - 1];
      return QuanVuPose.lerp(
        previous,
        pose,
        curve(ink.progress(time, start, end)),
      );
    }
    return _keys.last.$2;
  }

  QuanVuPose at(double time) {
    final pose = _at(time);
    final before = _at(max(0, time - 0.05));
    return pose.copyWith(
      sweep: ((pose.x - before.x) / QuanVuMoves.scale * 0.035).clamp(-1, 1),
    );
  }
}

abstract final class QuanVuMoves {
  /// Cỡ nhân vật trong trận so với cỡ vẽ.
  static const scale = 0.54;

  /// Quãng lao tới trong các chuỗi tư thế bên dưới. Trận kéo dài hoặc rút ngắn
  /// quãng này cho khớp chỗ đứng của mục tiêu.
  static const reach = 80.0;

  static QuanVuPose idle(double time) {
    final breath = sin(time * 2.6);
    return QuanVuPose(
      crouch: 3 + breath * 1.6,
      grip: Offset(20, -112 + breath * 1.4),
      blade: -1.12 + breath * 0.015,
    );
  }

  static const _windUp = QuanVuPose(
    crouch: 14,
    lean: -0.2,
    backFoot: Offset(-34, 0),
    frontFoot: Offset(20, 0),
    grip: Offset(-10, -122),
    blade: -2.75,
  );

  static const slashImpact = 0.55;

  static final slash = PoseTrack([
    (0, const QuanVuPose(), ink.linear),
    (0.24, _windUp, ink.easeOut),
    (0.3, _windUp, ink.linear),
    (
      0.46,
      _windUp.copyWith(
        x: 62,
        lean: 0.34,
        crouch: 10,
        backFoot: const Offset(-46, -10),
        frontFoot: const Offset(36, -4),
        blade: -2.9,
      ),
      ink.easeIn,
    ),
    (
      0.56,
      const QuanVuPose(
        x: 78,
        crouch: 20,
        lean: 0.4,
        backFoot: Offset(-52, 0),
        frontFoot: Offset(46, 0),
        grip: Offset(36, -94),
        blade: 0.5,
      ),
      ink.linear,
    ),
    (
      0.8,
      const QuanVuPose(
        x: 80,
        crouch: 22,
        lean: 0.44,
        backFoot: Offset(-54, 0),
        frontFoot: Offset(46, 0),
        grip: Offset(38, -88),
        blade: 0.72,
      ),
      ink.easeOut,
    ),
    (1.1, _hopBack.copyWith(x: 26), ink.easeInOut),
    (1.3, _land, ink.easeIn),
    (1.5, const QuanVuPose(), ink.easeOut),
  ]);

  static const _hopBack = QuanVuPose(
    y: -34,
    crouch: 0,
    lean: -0.08,
    backFoot: Offset(-22, -12),
    frontFoot: Offset(10, -18),
    grip: Offset(18, -108),
    blade: -0.5,
  );

  static const _land = QuanVuPose(crouch: 12, grip: Offset(20, -104));

  static const _charge = QuanVuPose(
    crouch: 26,
    lean: -0.12,
    backFoot: Offset(-44, 0),
    frontFoot: Offset(34, 0),
    grip: Offset(-16, -96),
    blade: -3,
    glow: 1,
  );

  /// Lúc lưỡi đao chạm đất trong [ultimate].
  static const ultimateCut = 1.02;

  static final ultimate = PoseTrack([
    (0, const QuanVuPose(glow: 1), ink.linear),
    (0.3, _charge, ink.easeOut),
    (0.62, _charge.copyWith(crouch: 30), ink.easeInOut),
    (
      0.78,
      _charge.copyWith(
        x: 40,
        y: -70,
        crouch: 6,
        lean: 0.1,
        backFoot: const Offset(-30, -16),
        frontFoot: const Offset(26, -34),
        grip: const Offset(4, -150),
        blade: -2.4,
      ),
      ink.easeOut,
    ),
    (
      0.9,
      _charge.copyWith(
        x: 58,
        y: -66,
        crouch: 6,
        lean: 0.05,
        backFoot: const Offset(-28, -14),
        frontFoot: const Offset(28, -30),
        grip: const Offset(8, -152),
        blade: -2.2,
      ),
      ink.easeInOut,
    ),
    (
      1.02,
      const QuanVuPose(
        x: 72,
        crouch: 28,
        lean: 0.46,
        backFoot: Offset(-56, 0),
        frontFoot: Offset(48, 0),
        grip: Offset(36, -84),
        blade: 0.55,
        glow: 1,
      ),
      ink.easeIn,
    ),
    (
      1.95,
      const QuanVuPose(
        x: 74,
        crouch: 30,
        lean: 0.5,
        backFoot: Offset(-58, 0),
        frontFoot: Offset(48, 0),
        grip: Offset(38, -80),
        blade: 0.7,
        glow: 0.8,
      ),
      ink.easeOut,
    ),
    (2.3, _hopBack.copyWith(x: 28), ink.easeInOut),
    (2.52, _land, ink.easeIn),
    (2.75, const QuanVuPose(), ink.easeOut),
  ]);

  static const _raised = QuanVuPose(
    grip: Offset(-2, -202),
    blade: -2.62,
    glow: 1,
    backFoot: Offset(-34, -22),
    frontFoot: Offset(36, -44),
    crouch: 2,
    lean: -0.02,
    head: 0.1,
  );

  /// Cú chém ở cảnh cuối của đoạn diễn.
  static final filmCut = PoseTrack([
    (0, _raised, ink.linear),
    (
      0.27,
      _raised.copyWith(
        grip: const Offset(-10, -200),
        blade: -2.86,
        backFoot: const Offset(-40, -26),
        frontFoot: const Offset(38, -50),
        crouch: 0,
        lean: -0.16,
        head: 0.12,
      ),
      ink.easeOut,
    ),
    (
      0.38,
      const QuanVuPose(
        crouch: 18,
        lean: 0.48,
        backFoot: Offset(-62, -8),
        frontFoot: Offset(46, -16),
        grip: Offset(38, -94),
        blade: 0.46,
        glow: 1,
      ),
      ink.easeIn,
    ),
    (
      1.25,
      const QuanVuPose(
        crouch: 24,
        lean: 0.55,
        backFoot: Offset(-66, -4),
        frontFoot: Offset(46, -12),
        grip: Offset(40, -86),
        blade: 0.62,
        glow: 1,
      ),
      ink.easeOut,
    ),
  ]);
}
