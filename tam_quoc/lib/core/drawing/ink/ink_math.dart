import 'dart:math';
import 'dart:ui';

/// Hàm nhỏ dùng cho hoạt hình vẽ bằng mã.
double clamp01(double value) => value.clamp(0.0, 1.0);

double lerp(double a, double b, double t) => a + (b - a) * t;

/// [time] đã đi được bao nhiêu phần của đoạn từ [start] tới [end], từ 0 tới 1.
double progress(double time, double start, double end) =>
    clamp01((time - start) / (end - start));

/// Lên trong đoạn thứ nhất, xuống trong đoạn thứ hai.
double pulse(double time, double up0, double up1, double down0, double down1) =>
    min(progress(time, up0, up1), 1 - progress(time, down0, down1));

double easeInOut(double k) => k < 0.5 ? 2 * k * k : 1 - pow(2 - 2 * k, 2) / 2;
double easeOut(double k) => 1 - pow(1 - k, 3).toDouble();
double easeOutStrong(double k) => 1 - pow(1 - k, 5).toDouble();
double easeIn(double k) => k * k * k;
double easeOutBack(double k) =>
    1 + 2.7 * pow(k - 1, 3) + 1.7 * pow(k - 1, 2).toDouble();
double linear(double k) => k;

/// Số trong khoảng 0-1, luôn như nhau với cùng [index]. Dùng để rải tia lửa,
/// mây, sợi râu mà mỗi khung hình vẫn đứng đúng chỗ.
double scatter(int index) {
  final value = sin(index * 127.1 + 11.7) * 43758.5453;
  return value - value.floorToDouble();
}

Offset rotated(double x, double y, double angle) =>
    Offset(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle));

/// Khớp giữa của một chi hai đốt nối [from] với [to]. [side] là 1 hoặc -1, cho
/// biết khớp gập về phía nào.
Offset solveJoint(
  Offset from,
  Offset to,
  double upper,
  double lower,
  double side,
) {
  final delta = to - from;
  final distance = max(delta.distance, 0.01);
  final reach = min(distance, upper + lower - 0.5);
  final along = (upper * upper - lower * lower + reach * reach) / (2 * reach);
  final height = sqrt(max(0, upper * upper - along * along));
  final unit = delta / distance;
  return Offset(
    from.dx + unit.dx * along - unit.dy * height * side,
    from.dy + unit.dy * along + unit.dx * height * side,
  );
}

/// Các điểm trên đường cong Bezier bậc ba.
List<Offset> bezier(Offset a, Offset b, Offset c, Offset d, [int steps = 14]) =>
    [for (var i = 0; i <= steps; i++) _bezierPoint(a, b, c, d, i / steps)];

Offset _bezierPoint(Offset a, Offset b, Offset c, Offset d, double k) {
  final q = 1 - k;
  return a * (q * q * q) +
      b * (3 * q * q * k) +
      c * (3 * q * k * k) +
      d * (k * k * k);
}

/// Điểm ở vị trí [k] (0-1) trên đường gấp khúc [points].
Offset pointOn(List<Offset> points, double k) {
  final at = clamp01(k) * (points.length - 1);
  final index = min(points.length - 2, at.floor());
  return Offset.lerp(points[index], points[index + 1], at - index)!;
}
