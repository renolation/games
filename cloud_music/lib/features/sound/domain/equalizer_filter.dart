import 'dart:math';

/// Thứ tự phải khớp với các hằng trong `ParametricEqualizer.java`.
enum FilterShape { peak, lowShelf, highShelf }

/// Một bộ lọc của bộ chỉnh âm.
class EqualizerFilter {
  const EqualizerFilter(this.shape, this.hertz, this.gain, this.q);

  final FilterShape shape;
  final double hertz;

  /// Tính bằng dB.
  final double gain;
  final double q;

  /// Bốn số, đúng thứ tự phía Android đọc.
  List<double> toNumbers() => [shape.index.toDouble(), hertz, gain, q];

  static EqualizerFilter? fromNumbers(Object? value) => switch (value) {
    [final num shape, final num hertz, final num gain, final num q]
        when shape >= 0 && shape < FilterShape.values.length =>
      EqualizerFilter(
        FilterShape.values[shape.toInt()],
        hertz.toDouble(),
        gain.toDouble(),
        q.toDouble(),
      ),
    _ => null,
  };

  /// Bình phương độ khuếch đại tại [at]. Cùng công thức với phía Android.
  double _powerAt(double at) {
    final a = pow(10, gain / 40).toDouble();
    final angle = 2 * pi * hertz / _sampleRate;
    final cosine = cos(angle);
    final alpha = sin(angle) / (2 * q);
    final double b0, b1, b2, a0, a1, a2;
    if (shape == FilterShape.peak) {
      (b0, b1, b2) = (1 + alpha * a, -2 * cosine, 1 - alpha * a);
      (a0, a1, a2) = (1 + alpha / a, -2 * cosine, 1 - alpha / a);
    } else {
      final sign = shape == FilterShape.lowShelf ? 1 : -1;
      final c = sign * cosine;
      final root = 2 * sqrt(a) * alpha;
      b0 = a * (a + 1 - (a - 1) * c + root);
      b1 = sign * 2 * a * (a - 1 - (a + 1) * c);
      b2 = a * (a + 1 - (a - 1) * c - root);
      a0 = a + 1 + (a - 1) * c + root;
      a1 = sign * -2 * (a - 1 + (a + 1) * c);
      a2 = a + 1 + (a - 1) * c - root;
    }
    double size(double x0, double x1, double x2) {
      final w = 2 * pi * at / _sampleRate;
      final real = x0 + x1 * cos(w) + x2 * cos(2 * w);
      final imaginary = x1 * sin(w) + x2 * sin(2 * w);
      return real * real + imaginary * imaginary;
    }

    return size(b0, b1, b2) / size(a0, a1, a2);
  }
}

/// Chỉ để ước lượng số dB hiện trên màn hình; lúc phát thì tính theo tần số
/// thật của bài.
const _sampleRate = 48000.0;

/// Chỗ được nâng nhiều nhất khi các bộ lọc cộng lại, tính bằng dB. Không nâng
/// chỗ nào thì là 0.
double highestGainOf(List<EqualizerFilter> filters) {
  final used = [
    for (final filter in filters)
      if (filter.gain != 0 && filter.hertz < _sampleRate * 0.49) filter,
  ];
  if (used.isEmpty) return 0;
  var highest = 1.0;
  void look(double hertz) {
    final power = used.fold(1.0, (sum, f) => sum * f._powerAt(hertz));
    highest = max(highest, power);
  }

  for (var hertz = 20.0; hertz < 20000; hertz *= 1.06) {
    look(hertz);
  }
  for (final filter in used) {
    look(filter.hertz);
  }
  return 10 * log(highest) / ln10;
}
