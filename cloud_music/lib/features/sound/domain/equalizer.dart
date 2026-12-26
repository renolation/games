import 'dart:math';

import 'equalizer_filter.dart';

/// Các dải của bộ chỉnh âm.
class EqualizerLayout {
  const EqualizerLayout({
    required this.frequencies,
    required this.minDb,
    required this.maxDb,
  });

  /// Bộ chỉnh âm của app, cách nhau một quãng tám. Mức chỉnh rộng bằng bộ chỉnh
  /// âm của Android mà bản trước dùng, để cài đặt cũ không bị cắt bớt.
  static const tenBands = EqualizerLayout(
    frequencies: [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000],
    minDb: -15,
    maxDb: 15,
  );

  /// Độ rộng của một dải, vừa đúng một quãng tám.
  static const _bandQ = 1.41;

  /// Tần số giữa của từng dải, tính bằng Hz, tăng dần.
  final List<double> frequencies;
  final double minDb;
  final double maxDb;

  List<EqualizerFilter> filtersFor(List<double> gains) => [
    for (final (i, gain) in gains.indexed)
      if (gain != 0)
        EqualizerFilter(FilterShape.peak, frequencies[i], gain, _bandQ),
  ];

  double clamp(double gain) => gain.clamp(minDb, maxDb).toDouble();
}

/// Đường chỉnh âm: tần số (Hz) và số dB tại đó. Lưu theo tần số chứ không theo
/// thứ tự dải, để dùng được trên máy có số dải khác.
class EqualizerCurve {
  const EqualizerCurve(this.points);

  static const flat = EqualizerCurve({});

  /// Khóa là số Hz làm tròn.
  final Map<int, double> points;

  /// Mức chỉnh cho từng dải của máy này. Giữa hai điểm thì nội suy theo thang
  /// log của tần số, vì tai nghe theo quãng; ngoài hai đầu thì giữ mức cuối.
  List<double> gainsFor(EqualizerLayout layout) => [
    for (final frequency in layout.frequencies)
      layout.clamp(_gainAt(frequency)),
  ];

  double _gainAt(double frequency) {
    if (points.isEmpty) return 0;
    final sorted = points.keys.toList()..sort();
    if (frequency <= sorted.first) return points[sorted.first]!;
    if (frequency >= sorted.last) return points[sorted.last]!;
    final above = sorted.indexWhere((f) => f >= frequency);
    final (low, high) = (sorted[above - 1], sorted[above]);
    final t = log(frequency / low) / log(high / low);
    return points[low]! + (points[high]! - points[low]!) * t;
  }

  /// Dạng "60:5.0,230:3.0".
  String encode() => [
    for (final MapEntry(key: frequency, value: gain) in points.entries)
      '$frequency:$gain',
  ].join(',');

  /// Dữ liệu hỏng thì coi như đường phẳng.
  static EqualizerCurve decode(String? text) {
    if (text == null || text.isEmpty) return flat;
    final points = <int, double>{};
    for (final part in text.split(',')) {
      final (frequency, gain) = switch (part.split(':')) {
        [final f, final g] => (int.tryParse(f), double.tryParse(g)),
        _ => (null, null),
      };
      if (frequency == null || gain == null) return flat;
      if (!gain.isFinite || frequency <= 0) return flat;
      points[frequency] = gain;
    }
    return EqualizerCurve(points);
  }
}

enum EqualizerPreset {
  custom(EqualizerCurve.flat),
  flat(EqualizerCurve.flat),
  bass(EqualizerCurve({60: 6, 150: 4.5, 400: 1.5, 1000: 0, 16000: 0})),
  vocal(
    EqualizerCurve({60: -2, 250: 0, 1000: 3, 3000: 4, 6000: 1.5, 14000: 0}),
  ),
  acoustic(
    EqualizerCurve({60: 3, 250: 1.5, 1000: 0, 3000: 1.5, 8000: 3, 14000: 2}),
  ),
  rock(
    EqualizerCurve({60: 4.5, 250: 2, 1000: -1.5, 3500: 2, 8000: 4, 14000: 4}),
  );

  const EqualizerPreset(this.curve);

  /// Với [custom] thì đường thật nằm ở `SoundSettings.customCurve`.
  final EqualizerCurve curve;
}
