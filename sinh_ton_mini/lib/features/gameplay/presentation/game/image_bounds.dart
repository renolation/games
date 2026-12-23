import 'dart:ui';

extension ImageBounds on Image {
  /// Toàn bộ ảnh, dùng làm vùng nguồn khi vẽ co giãn.
  Rect get bounds => Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
}
