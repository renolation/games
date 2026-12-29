import 'dart:math';
import 'dart:ui';

import '../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../core/drawing/ink/ink_layers.dart';
import '../../../../core/drawing/ink/ink_math.dart';

/// Hiệu ứng dùng chung cho trận và các đoạn ultimate. Mỗi hàm vẽ một khung hình,
/// [k] là phần đã chạy từ 0 tới 1; ngoài khoảng đó thì không vẽ gì.
abstract final class InkEffects {
  static const jade = Color(0xFF7DF0B8);
  static const gold = Color(0xFFFFE08A);

  /// Tia sáng loé bốn cánh.
  static void flare(InkCanvas c, Offset at, double radius, double strength) {
    if (strength <= 0) return;
    c.scoped(() {
      c
        ..translate(at)
        ..isAdditive = true
        ..glow(Offset.zero, radius * 0.9, const Color(0xCC78FFC8), strength)
        ..alpha = strength;
      void cross(double thickness, List<double> reach) {
        for (final length in reach) {
          c
            ..rotate(pi / 2)
            ..brush(
              [Offset.zero, Offset(length * 0.3, 0), Offset(length, 0)],
              thickness,
              const Color(0xFFD9FFE9),
              1,
            );
        }
      }

      cross(radius * 0.07, [
        radius * 1.5,
        radius * 0.8,
        radius * 1.5,
        radius * 0.8,
      ]);
      c.rotate(pi / 4);
      cross(radius * 0.045, List.filled(4, radius * 0.45));
    });
  }

  /// Vạch tốc độ lao từ [center] ra ngoài.
  static void speedLines(
    InkCanvas c,
    double t, {
    required int count,
    required Color color,
    required double strength,
    required Offset center,
    double inner = 210,
  }) => c.scoped(() {
    c
      ..isAdditive = true
      ..translate(center);
    for (var i = 0; i < count; i++) {
      final ray = Offset.fromDirection(scatter(i) * 2 * pi);
      final q = (t * 2.6 + scatter(i + 50)) % 1;
      final r = lerp(inner, 620, q);
      c
        ..alpha =
            strength *
            (0.25 + scatter(i + 5) * 0.75) *
            sin(min(1, q * 2) * pi / 2)
        ..brush(
          [ray * r, ray * (r + 120), ray * (r + 330)],
          5 + scatter(i + 7) * 11,
          color,
          0.05,
          1,
        );
    }
  });

  /// Tàn lửa bay lên khắp khung 390 x 844.
  static void embers(InkCanvas c, double t, int count, List<Color> colors) =>
      c.scoped(() {
        c.isAdditive = true;
        for (var i = 0; i < count; i++) {
          final q = (t * (0.22 + scatter(i) * 0.4) + scatter(i + 30)) % 1;
          final at = Offset(
            lerp(
              -60,
              450,
              (scatter(i + 60) + q * 0.7 + sin(q * 9 + i) * 0.03 + 4) % 1,
            ),
            lerp(900, -60, q),
          );
          final size = 1 + pow(scatter(i + 3), 3) * 4;
          c
            ..alpha = sin(q * pi)
            ..scoped(() {
              c
                ..translate(at)
                ..rotate(q * 9 + i)
                ..oval(
                  Offset.zero,
                  size * 1.5,
                  size * 0.7,
                  colors[i % colors.length],
                );
            });
          if (i % 4 == 0) {
            c.glow(at, size * 7, const Color(0x595AFFB4), sin(q * pi));
          }
        }
      });

  /// Nhát chém dọc [curve]: nhiều lớp màu, lõi trắng, sợi rách ở mép.
  static void slash(
    InkCanvas c,
    List<Offset> curve,
    double width,
    double shown,
    double strength,
  ) {
    if (strength <= 0) return;
    final count = max(3, (curve.length * shown).ceil());
    final points = curve.sublist(0, min(curve.length, count));
    c.scoped(() {
      c
        ..alpha = strength
        ..brush(points, width * 1.5, const Color(0xBF043C30), 0.02, 0.05)
        ..isAdditive = true
        ..brush(points, width * 1.15, const Color(0xCC149664), 0.02, 0.05)
        ..brush(points, width * 0.8, const Color(0xBF46F0A5), 0.02, 0.05)
        ..brush(points, width * 0.42, const Color(0xFFC8FFE4), 0.02, 0.05)
        ..brush(points, width * 0.2, const Color(0xFFFFFFFF), 0.02, 0.05);
      final n = points.length;
      for (var i = 0; i < 14; i++) {
        final shift = (scatter(i) - 0.5) * width * 1.7;
        final start = (scatter(i + 5) * n * 0.5).floor();
        final length = (n * (0.25 + scatter(i + 8) * 0.35)).floor();
        if (min(n, start + length) - start <= 3) continue;
        c.brush(
          [
            for (var j = start; j < min(n, start + length); j++)
              if (points[min(n - 1, j + 1)] - points[max(0, j - 1)]
                  case final delta)
                points[j] +
                    Offset(-delta.dy, delta.dx) /
                        max(delta.distance, 0.001) *
                        shift,
          ],
          1.5 + scatter(i + 2) * 4,
          i % 3 != 0 ? const Color(0xCC8CFFCD) : const Color(0xCCFFECAA),
          0.05,
          0.05,
        );
      }
    });
  }

  /// Chớp nổ tại chỗ trúng đòn, tô theo [color].
  static void burst(
    InkCanvas c,
    Offset at,
    double k, {
    double size = 1,
    Color color = const Color(0xFFFFB347),
  }) {
    if (k <= 0 || k >= 1) return;
    final light = Color.lerp(color, const Color(0xFFFFFFFF), 0.75)!;
    c.scoped(() {
      c.translate(at);
      final e = easeOutStrong(k);
      c
        ..glow(
          Offset.zero,
          95 * size * (0.6 + e * 0.5),
          color,
          pow(1 - k, 1.5).toDouble(),
        )
        ..isAdditive = true
        ..alpha = pow(1 - k, 1.3).toDouble();
      for (var i = 0; i < 15; i++) {
        final ray = Offset.fromDirection(i / 15 * 2 * pi + scatter(i));
        final r0 = lerp(4, 46, e) * size;
        final r1 = r0 + lerp(56, 6, k) * size * (0.4 + scatter(i + 9));
        c.brush(
          [ray * r0, ray * ((r0 + r1) / 2), ray * r1],
          (3 + scatter(i + 4) * 7) * size * (1 - k),
          i.isOdd ? color : light,
          1,
        );
      }
      c.alpha = 1 - k;
      for (var i = 0; i < 20; i++) {
        final angle = scatter(i + 40) * 2 * pi;
        final speed = (50 + scatter(i + 41) * 120) * size;
        final spark = Offset(
          cos(angle) * speed * e,
          sin(angle) * speed * e * 0.8 + 70 * k * k * size,
        );
        c.line(
          spark,
          spark -
              Offset(
                cos(angle) * 13 * (1 - k) * size,
                sin(angle) * 11 * (1 - k) * size + 3 * k,
              ),
          2.2 * (1 - k) + 0.3,
          i.isOdd ? color : light,
        );
      }
      if (k < 0.35) {
        const white = Color(0xFFFFFFFF);
        c
          ..alpha = 1 - k / 0.35
          ..discShader(
            Offset.zero,
            34 * size,
            linearRadial(34 * size, [
              white,
              white,
              color,
              color.withValues(alpha: 0),
            ]),
          );
      }
    });
  }

  static Shader linearRadial(double radius, List<Color> colors) =>
      Gradient.radial(Offset.zero, radius, colors, [
        for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
      ]);

  /// Vòng sóng loang trên mặt đất.
  static void groundRing(
    InkCanvas c,
    Offset at,
    double k,
    double radius,
    Color color,
  ) {
    if (k <= 0 || k >= 1) return;
    c.scoped(() {
      final strength = pow(1 - k, 1.2).toDouble();
      c
        ..translate(at)
        ..scale(1, 0.34)
        ..isAdditive = true
        ..alpha = strength * 0.35
        ..ring(Offset.zero, radius * easeOutStrong(k), 16 * (1 - k) + 2, color)
        ..alpha = strength
        ..ring(Offset.zero, radius * easeOutStrong(k), 5 * (1 - k) + 1, color);
    });
  }

  static void dust(
    InkCanvas c,
    InkLayer smoke,
    Offset at,
    double k, {
    double size = 1,
    double drift = 0,
  }) {
    if (k <= 0 || k >= 1) return;
    final q = easeOut(k);
    c.scoped(() {
      c.alpha *= pow(1 - k, 1.3) * 0.55;
      for (var i = 0; i < 11; i++) {
        final side = (scatter(i + 3) - 0.5) * 2 + drift * 0.6;
        final z = (0.35 + scatter(i + 6) * 0.5 + q * 0.8) * size;
        c.scoped(() {
          c
            ..translate(
              at +
                  Offset(side * 64 * q * size, -scatter(i) * 22 * q * size - 3),
            )
            ..scale(z, z * 0.72)
            ..rotate(scatter(i) * 6 + k)
            ..layer(smoke);
        });
      }
    });
  }

  static final _rock = Path()
    ..moveTo(-1, -0.4)
    ..lineTo(0.3, -1)
    ..lineTo(1, 0.2)
    ..lineTo(-0.2, 0.8)
    ..close();

  static void rocks(InkCanvas c, Offset at, double k, {double size = 1}) {
    if (k <= 0 || k >= 1) return;
    c.scoped(() {
      c.alpha *= k > 0.75 ? (1 - k) * 4 : 1;
      for (var i = 0; i < 13; i++) {
        final vx = (scatter(i + 11) - 0.45) * 210 * size;
        final vy = -(90 + scatter(i + 13) * 170) * size;
        final radius = (2 + scatter(i + 15) * 4.5) * size;
        c.scoped(() {
          c
            ..translate(
              at +
                  Offset(
                    vx * k,
                    min(8 * scatter(i), vy * k + 260 * size * k * k),
                  ),
            )
            ..rotate(i + k * 9)
            ..scale(radius)
            ..fill(_rock, const Color(0xFF6D5637))
            ..stroke(_rock, 1.2 / radius, const Color(0xFF1A1214));
        });
      }
    });
  }

  /// Vết nứt dọc hàng địch từ [top] tới [bottom], cháy sáng rồi nguội dần.
  static void crack(
    InkCanvas c,
    Offset top,
    Offset bottom, {
    required double shown,
    required double heat,
    required double strength,
  }) {
    if (shown <= 0 || strength <= 0) return;
    final points = [
      for (var i = 0; i <= 22; i++)
        Offset.lerp(top, bottom, i / 22)! +
            Offset((scatter(i + 70) - 0.5) * 15 + sin(i / 22 * 6) * 6, 0),
    ];
    final count = max(2, (points.length * shown).ceil());
    final line = points.sublist(0, count);
    void draw(double width, Color color) {
      c.brush(line, width, color, 0.35, 0.15);
      for (var i = 2; i < count - 1; i += 2) {
        final side = i % 4 != 0 ? 1 : -1;
        final from = line[i];
        final length = (16 + scatter(i) * 30) * width / 12 * side;
        c.brush(
          [
            from,
            from + Offset(length * 0.6, (scatter(i + 3) - 0.3) * 10),
            from + Offset(length, (scatter(i + 5) - 0.3) * 22),
          ],
          width * 0.55,
          color,
          1,
        );
      }
    }

    c.scoped(() {
      c.alpha = strength;
      draw(15, const Color(0xD9180E0A));
      if (heat <= 0) return;
      c
        ..isAdditive = true
        ..alpha = strength * heat;
      draw(10, const Color(0xFF1FAE7C));
      draw(4.5, const Color(0xFFD9FFE9));
      for (var i = 0; i < count; i += 5) {
        c.glow(line[i], 34, const Color(0x8032F0A0), strength * heat);
      }
    });
  }
}
