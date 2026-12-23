import 'dart:math';
import 'dart:ui';

import '../../../domain/balance.dart';

/// Chọn một điểm trong sân, ngay ngoài vùng nhìn [view], cho địch có bán kính
/// [radius]. Cạnh nào của vùng nhìn đã sát biên sân thì không dùng được.
Offset spawnPosition(Random random, Rect view, double radius) {
  final low = radius;
  final high = Balance.arenaSize - radius;
  // Nới thêm bán kính để địch khuất hẳn lúc xuất hiện.
  final frame = view.inflate(radius);
  bool inside(double value) => value >= low && value <= high;

  final sides = [
    if (inside(frame.left)) (x: frame.left, y: null),
    if (inside(frame.right)) (x: frame.right, y: null),
    if (inside(frame.top)) (x: null, y: frame.top),
    if (inside(frame.bottom)) (x: null, y: frame.bottom),
  ];
  double between(double from, double to) {
    final start = from.clamp(low, high);
    return start + random.nextDouble() * (to.clamp(low, high) - start);
  }

  // Chỉ xảy ra khi màn hình rộng hơn cả sân: không còn chỗ khuất nào.
  if (sides.isEmpty) return Offset(low, between(low, high));

  final side = sides[random.nextInt(sides.length)];
  return Offset(
    side.x ?? between(frame.left, frame.right),
    side.y ?? between(frame.top, frame.bottom),
  );
}
