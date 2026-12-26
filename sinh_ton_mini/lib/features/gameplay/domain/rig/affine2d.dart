import 'dart:math' as math;
import 'dart:typed_data';

/// Biến đổi affine 2D: `x' = a·x + c·y + e`, `y' = b·x + d·y + f`.
///
/// Cùng quy ước với ma trận SVG `[a, b, c, d, e, f]` trong `rig.json`. Dart
/// thuần để viết test; `presentation` đổi sang `Matrix4` khi vẽ.
class Affine2D {
  const Affine2D(this.a, this.b, this.c, this.d, this.e, this.f);

  final double a, b, c, d, e, f;

  static const identity = Affine2D(1, 0, 0, 1, 0, 0);

  factory Affine2D.translate(double dx, double dy) =>
      Affine2D(1, 0, 0, 1, dx, dy);

  factory Affine2D.scale(double sx, double sy) => Affine2D(sx, 0, 0, sy, 0, 0);

  /// Góc tính bằng độ, dương là theo chiều kim đồng hồ (hệ toạ độ y đi xuống).
  factory Affine2D.rotationDeg(double deg) {
    final r = deg * math.pi / 180;
    final cos = math.cos(r), sin = math.sin(r);
    return Affine2D(cos, sin, -sin, cos, 0, 0);
  }

  /// Nghiêng ngang: `x' = x + tan(deg)·y`.
  factory Affine2D.skewXDeg(double deg) =>
      Affine2D(1, 0, math.tan(deg * math.pi / 180), 1, 0, 0);

  /// Tích `this · other`: điểm đi qua [other] trước rồi tới `this`.
  Affine2D multiply(Affine2D o) => Affine2D(
    a * o.a + c * o.b,
    b * o.a + d * o.b,
    a * o.c + c * o.d,
    b * o.c + d * o.d,
    a * o.e + c * o.f + e,
    b * o.e + d * o.f + f,
  );

  Affine2D operator *(Affine2D o) => multiply(o);

  Affine2D inverse() {
    final det = a * d - b * c;
    final ia = d / det, ib = -b / det, ic = -c / det, id = a / det;
    return Affine2D(ia, ib, ic, id, -(ia * e + ic * f), -(ib * e + id * f));
  }

  (double, double) apply(double x, double y) =>
      (a * x + c * y + e, b * x + d * y + f);

  /// Bộ nhớ cột-trước cho `Matrix4`/`Canvas.transform` (affine 2D nhúng vào 4×4).
  Float64List toMatrix4Storage() => Float64List.fromList([
    a, b, 0, 0, //
    c, d, 0, 0, //
    0, 0, 1, 0, //
    e, f, 0, 1, //
  ]);

  @override
  String toString() => 'Affine2D($a, $b, $c, $d, $e, $f)';
}
