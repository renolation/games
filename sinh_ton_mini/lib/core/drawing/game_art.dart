import 'dart:ui';

import 'svg_path.dart';

/// Hình của vũ khí, đồ và chỉ số, lấy từ bản vẽ: khung 64x64, mỗi lớp là một
/// màu tô và một đường viền chung.
enum GameArt {
  pistol([
    (0xFF94A3B8, 'M8 20H54V32H34L30 40H22L20 54H8L12 32H8Z'),
    (0xFFB45309, 'M12 32H24L20 54H8Z'),
    (0xFFF1F5F9, 'M16 24H46V27H16Z'),
  ]),
  shotgun([
    (0xFF64748B, 'M18 20H60V32H18Z'),
    (0xFFB45309, 'M4 30L20 20V34L8 48H4Z'),
    (0xFFD97706, 'M34 32H50V40H34Z'),
  ]),
  crossbow([
    (0xFFB45309, 'M36 6Q62 32 36 58L31 52Q48 32 31 12Z'),
    (0xFFD97706, 'M6 28H46V36H6Z'),
    (0xFFE2E8F0, 'M46 23L61 32L46 41Z'),
  ]),
  dart([
    (0xFFCBD5E1, 'M32 4L38 26L60 32L38 38L32 60L26 38L4 32L26 26Z'),
    (0xFF64748B, 'M32 20L44 32L32 44L20 32Z'),
    (0xFF0B0D1A, 'M32 28A4 4 0 1 1 31.9 28Z'),
  ]),
  lightningStaff([
    (0xFF92400E, 'M8 56L36 26L43 32L15 61Z'),
    (0xFF7C3AED, 'M44 5A15 15 0 1 1 43.9 5Z'),
    (0xFFFDE047, 'M46 9L37 21H43L40 32L52 17H46Z'),
  ]),
  woodenSword([
    (0xFFE2E8F0, 'M59 5L55 21L30 45L19 34L43 9Z'),
    (0xFFF59E0B, 'M12 32L32 52L27 57L7 37Z'),
    (0xFF92400E, 'M14 47L19 52L10 61L4 54Z'),
  ]),
  bread([
    (
      0xFFF59E0B,
      'M6 38Q4 26 20 20L44 12Q58 10 60 22Q60 32 46 38L22 48Q8 50 6 38Z',
    ),
    (0xFF22C55E, 'M10 41Q24 37 57 23Q58 30 46 36L22 46Q12 48 10 41Z'),
    (0xFFFDE68A, 'M24 21L31 31L35 29L29 19Z'),
  ]),
  chili([
    (0xFFEF4444, 'M44 14Q56 26 44 42Q30 60 6 58Q26 50 30 32Q32 16 44 14Z'),
    (0xFF22C55E, 'M42 16Q42 4 54 4L56 9Q48 9 49 18Z'),
    (0xFFFECACA, 'M44 22Q48 30 38 40L35 37Q42 30 40 23Z'),
  ]),
  flipFlops([
    (
      0xFF38BDF8,
      'M20 4Q40 0 44 18Q46 32 42 44Q40 62 28 60Q16 58 18 42Q8 20 20 4Z',
    ),
    (
      0xFFE0F2FE,
      'M24 10Q36 8 38 20Q40 32 36 44Q34 54 28 54Q22 52 24 40Q16 22 24 10Z',
    ),
    (0xFF1D4ED8, 'M29 12L43 32L38 35L30 23L21 35L16 31Z'),
  ]),
  conicalHat([
    (0xFFFDE68A, 'M32 8L62 46Q32 58 2 46Z'),
    (0xFFF59E0B, 'M20 23H44L48 28H16Z'),
    (0xFFFB7185, 'M14 50Q32 66 50 50L45 50Q32 58 19 50Z'),
  ]),
  milkCoffee([
    (0xFFE0F2FE, 'M12 12H52L45 60H19Z'),
    (0xFF78350F, 'M16 28H48L44 57H20Z'),
    (0xFFFEF3C7, 'M19 45H45L44 57H20Z'),
  ]),
  magnet([
    (
      0xFFEF4444,
      'M8 10H24V34Q24 42 32 42Q40 42 40 34V10H56V36Q56 58 32 58Q8 58 8 36Z',
    ),
    (0xFFE2E8F0, 'M8 10H24V20H8Z'),
    (0xFFE2E8F0, 'M40 10H56V20H40Z'),
  ]),
  maxHp([
    (0xFFFB7185, 'M32 56L8 32Q0 18 12 10Q24 6 32 20Q40 6 52 10Q64 18 56 32Z'),
    (0xFFFFE4E9, 'M14 18Q18 12 24 16L20 22Q16 22 15 27Z'),
  ]),
  armor([
    (0xFF60A5FA, 'M32 4L56 12V32Q54 50 32 60Q10 50 8 32V12Z'),
    (0xFF1D4ED8, 'M32 12L48 17V32Q46 44 32 51Z'),
  ]),
  dodge([
    (0xFF5EEAD4, 'M4 12L28 32L4 52V38L12 32L4 26Z'),
    (0xFF2DD4BF, 'M30 12L58 32L30 52V38L39 32L30 26Z'),
  ]),
  lifesteal([
    (0xFFEF4444, 'M32 4Q54 30 52 42Q50 60 32 60Q14 60 12 42Q10 30 32 4Z'),
    (0xFFFECACA, 'M20 42Q20 34 26 26L28 30Q24 36 25 44Z'),
  ]),
  fireRate([
    (0xFFFDE047, 'M36 4L12 36H28L22 60L52 24H34Z'),
    (0xFFFFFBEB, 'M34 12L22 29H28Z'),
  ]),
  range([
    (0xFFEF4444, 'M32 5A27 27 0 1 1 31.9 5Z'),
    (0xFFF1F5F9, 'M32 15A17 17 0 1 1 31.9 15Z'),
    (0xFFEF4444, 'M32 25A7 7 0 1 1 31.9 25Z'),
  ]),
  gems([
    (0xFF38BDF8, 'M16 10H48L60 26L32 58L4 26Z'),
    (0xFFBAE6FD, 'M22 26H42L32 54Z'),
  ]);

  const GameArt(this._layers);

  static const _viewSize = 64.0;
  static final _outline = Paint()
    ..color = const Color(0xFF0B0D1A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeJoin = StrokeJoin.round;

  /// Các chỉ số dùng chung hình với một món có sẵn.
  static const _shared = {
    'regen': bread,
    'damage': chili,
    'crit': dart,
    'moveSpeed': flipFlops,
  };

  /// Đọc chuỗi path một lần cho mỗi hình.
  static final _cache = <GameArt, List<(Paint, Path)>>{};

  final List<(int, String)> _layers;

  /// Hình ứng với một loại vũ khí, đồ hoặc chỉ số, tìm theo tên enum để `core`
  /// không phụ thuộc feature.
  static GameArt of(Enum type) =>
      _shared[type.name] ?? values.byName(type.name);

  /// Vẽ hình với tâm tại gốc tọa độ, cạnh dài [size].
  void paint(Canvas canvas, double size) {
    final layers = _cache[this] ??= [
      for (final (color, data) in _layers)
        (Paint()..color = Color(color), parseSvgPath(data)),
    ];
    canvas
      ..save()
      ..scale(size / _viewSize)
      ..translate(-_viewSize / 2, -_viewSize / 2);
    for (final (paint, path) in layers) {
      canvas
        ..drawPath(path, paint)
        ..drawPath(path, _outline);
    }
    canvas.restore();
  }
}
