import 'dart:math';

/// Màu nền và màu chữ lấy từ ảnh bìa, dạng 0xAARRGGBB.
class CoverPalette {
  const CoverPalette({required this.background, required this.foreground});

  static const fallback = CoverPalette(
    background: 0xFF3A4440,
    foreground: 0xFFFFFFFF,
  );

  final int background;
  final int foreground;

  /// Tương phản tối thiểu của chữ trên nền.
  static const minContrast = 4.5;

  /// [rgba] là điểm ảnh dạng RGBA, 4 byte mỗi điểm.
  factory CoverPalette.fromPixels(List<int> rgba) {
    // Gom theo 4 bit mỗi kênh, ưu tiên màu đậm để gáy đĩa không bị xám.
    final weight = <int, double>{};
    final sum = <int, List<int>>{};
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
      if (rgba[i + 3] < 128) continue;
      final key = (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4);
      final high = max(r, max(g, b)), low = min(r, min(g, b));
      final saturation = high == 0 ? 0.0 : (high - low) / high;
      weight[key] = (weight[key] ?? 0) + 0.3 + saturation;
      final s = sum.putIfAbsent(key, () => [0, 0, 0, 0]);
      s[0] += r;
      s[1] += g;
      s[2] += b;
      s[3]++;
    }
    if (weight.isEmpty) return fallback;
    final best = weight.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final s = sum[best]!;
    final background = _argb(s[0] ~/ s[3], s[1] ~/ s[3], s[2] ~/ s[3]);

    final candidates =
        weight.entries.where((e) => e.value > rgba.length / 4 * 0.03).map((e) {
          final s = sum[e.key]!;
          return _argb(s[0] ~/ s[3], s[1] ~/ s[3], s[2] ~/ s[3]);
        }).toList()..sort(
          (a, b) => contrast(b, background).compareTo(contrast(a, background)),
        );
    if (candidates.isNotEmpty &&
        contrast(candidates.first, background) >= minContrast) {
      return CoverPalette(background: background, foreground: candidates.first);
    }
    // Đen hoặc trắng: với mọi màu nền, luôn có một màu đạt trên 4,5.
    const black = 0xFF000000, white = 0xFFFFFFFF;
    return CoverPalette(
      background: background,
      foreground: contrast(white, background) >= contrast(black, background)
          ? white
          : black,
    );
  }

  /// Trộn [background] về phía [base] tới khi [text] đọc được trên đó.
  static int readableTint(
    int background, {
    required int base,
    required int text,
  }) {
    for (var amount = 0.45; amount > 0; amount -= 0.05) {
      final mixed = mix(base, background, amount);
      if (contrast(mixed, text) >= minContrast) return mixed;
    }
    return base;
  }

  static int mix(int a, int b, double t) {
    int channel(int shift) {
      final from = a >> shift & 0xFF, to = b >> shift & 0xFF;
      return (from + (to - from) * t).round();
    }

    return _argb(channel(16), channel(8), channel(0));
  }

  static double contrast(int a, int b) {
    final x = _luminance(a), y = _luminance(b);
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  static double _luminance(int color) {
    double linear(int channel) {
      final v = channel / 255;
      return v <= 0.04045
          ? v / 12.92
          : pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * linear(color >> 16 & 0xFF) +
        0.7152 * linear(color >> 8 & 0xFF) +
        0.0722 * linear(color & 0xFF);
  }

  static int _argb(int r, int g, int b) => 0xFF000000 | r << 16 | g << 8 | b;
}
