import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../../core/drawing/ink/ink_layers.dart';
import '../../../../../core/drawing/ink/ink_math.dart';
import 'quan_vu_pose.dart';

/// Các phần của Quan Vũ. Khối cứng (giáp, mặt, đao) là mảnh vẽ sẵn; vải, râu,
/// mắt và rồng tính lại mỗi khung hình theo thời gian và gió.
///
/// Chuyển từ `docs/goc/quanvu/quanvu.js`, số đo giữ nguyên bản đó.
class QuanVuArt {
  QuanVuArt(this.layers)
    : _scales = ImageShader(
        layers['strip'].image,
        TileMode.repeated,
        TileMode.clamp,
        Matrix4Identity.storage,
        filterQuality: FilterQuality.medium,
      );

  final InkLayers layers;
  final ImageShader _scales;

  static const outline = Color(0xFF1A1214);

  /// [layers] do nơi nạp hình giữ và bỏ.
  void dispose() => _scales.dispose();

  // ---- Chân dung lớn, gốc giữa hai mắt

  /// [isClose] dùng bộ mảnh nét hơn cho cảnh cận mặt.
  void bust(
    InkCanvas c,
    double t, {
    double wind = 1,
    double openEyes = 1,
    double glow = 0,
    bool isClose = false,
  }) => c.scoped(() {
    final detail = isClose ? '3_2' : '2_2';
    _ribbons(c, t, wind);
    c
      ..layer(layers['torso$detail'], Offset(0, sin(t * 2.2) * 2))
      ..layer(layers['head$detail']);
    _eyes(c, openEyes, glow);
    _beard(c, t, wind);
    c.layer(layers['hood$detail']);
  });

  void _ribbons(InkCanvas c, double t, double wind) {
    double wave(double k, double size) =>
        sin(t * 3.6 + k) * size * (0.4 + wind * 0.6);
    for (final (drop, phase, colors) in const [
      (0.0, 0.4, [Color(0xFF0A3027), Color(0xFF15604A), Color(0xFF0A2F28)]),
      (20.0, 2.0, [Color(0xFF1A6A50), Color(0xFF35A57C), Color(0xFF125040)]),
    ]) {
      final end = -230 - 150 * wind;
      final top = bezier(
        Offset(-100, -86 + drop),
        Offset(-180, -150 + drop + wave(phase, 20)),
        Offset(end * 0.72, -20 + drop + wave(phase + 1, 34)),
        Offset(end, -84 + drop * 3 + wave(phase + 2, 44)),
        22,
      );
      double width(int i) =>
          lerp(24, 46, i / 22) * (1 - 0.2 * sin(i * 0.5 + t * 3));
      final shape = Path()..moveTo(top[0].dx, top[0].dy);
      for (final point in top.skip(1)) {
        shape.lineTo(point.dx, point.dy);
      }
      final tip = top[22];
      final tipWidth = width(22);
      shape
        ..lineTo(tip.dx - 34, tip.dy - 4)
        ..lineTo(tip.dx - 8, tip.dy + tipWidth * 0.5)
        ..lineTo(tip.dx - 40, tip.dy + tipWidth + 8);
      for (var i = 22; i >= 0; i--) {
        shape.lineTo(top[i].dx + wave(i * 0.2, 3), top[i].dy + width(i));
      }
      shape.close();
      final fold = Path();
      final hem = Path();
      for (var i = 0; i <= 22; i++) {
        final point = top[i];
        final foldY = point.dy + width(i) * 0.5;
        if (i == 0) {
          fold.moveTo(point.dx, foldY);
          hem.moveTo(point.dx, point.dy + 5);
        } else {
          fold.lineTo(point.dx, foldY);
          hem.lineTo(point.dx, point.dy + 5);
        }
      }
      c
        ..fillShader(
          shape,
          linearShader(const Offset(-100, 0), Offset(end, 0), colors),
        )
        ..stroke(shape, 4.5, outline)
        ..stroke(fold, 7, const Color(0x80001012))
        ..stroke(hem, 2.6, const Color(0xFFD9A548));
    }
  }

  void _eyes(InkCanvas c, double open, double glow) {
    final o = open.clamp(0.0, 1.1);
    for (final side in const [-1.0, 1.0]) {
      c.scoped(() {
        c
          ..scale(side, 1)
          ..translate(const Offset(9, -3))
          ..scale(0.82);
        if (open > 0.04) _eyeball(c, o, side, glow);
        c
          ..brush(
            bezier(
              const Offset(9, 10),
              Offset(32, 2 - 22 * o + 4 * (1 - o)),
              Offset(64, -5 - 26 * o),
              const Offset(118, -46),
            ),
            12,
            const Color(0xFF0C0608),
            0.45,
            0.02,
          )
          ..brush(
            bezier(
              const Offset(20, 7),
              Offset(50, 12 * o + 4),
              const Offset(78, -6),
              const Offset(102, -30),
            ),
            4.2,
            const Color(0xFF1C080A),
            0.25,
            0.1,
          )
          ..brush(
            bezier(
              const Offset(20, -14),
              const Offset(42, -32),
              const Offset(70, -36),
              const Offset(104, -52),
            ),
            2.6,
            const Color(0xE632080C),
            0.1,
            0.1,
          );
      });
    }
  }

  void _eyeball(InkCanvas c, double o, double side, double glow) {
    final white = Path()
      ..moveTo(15, 6)
      ..cubicTo(34, 2 - 20 * o, 62, -4 - 25 * o, 98, -34)
      ..cubicTo(84, -10 + 4 * o, 52, 10 * o + 2, 15, 6)
      ..close();
    final center = Offset(side > 0 ? 55 : 57, -11);
    final isGlowing = glow > 0;
    c
      ..fillShader(
        white,
        linearShader(const Offset(0, -28), const Offset(0, 8), const [
          Color(0xFFA98F80),
          Color(0xFFFFF4E0),
          Color(0xFFE6C8B0),
        ]),
      )
      ..save()
      ..canvas.clipPath(white);
    c.discShader(
      center,
      14.5,
      Gradient.radial(
        center + const Offset(0, 3),
        16,
        isGlowing
            ? const [
                Color(0xFFF2FFD0),
                Color(0xFF4DFCA8),
                Color(0xFF0F8A5C),
                Color(0xFF042C22),
              ]
            : const [
                Color(0xFFD99A4C),
                Color(0xFF7A3F18),
                Color(0xFF2C1208),
                Color(0xFF2C1208),
              ],
        isGlowing ? const [0, 0.333, 0.667, 1] : const [0, 0.5, 1, 1],
      ),
    );
    for (var i = 0; i < 18; i++) {
      final ray = Offset.fromDirection(i / 18 * 2 * pi);
      c.line(
        center + ray * 6,
        center + ray * 12,
        0.8,
        isGlowing ? const Color(0x8CE6FFDC) : const Color(0x59FFD28C),
      );
    }
    final lid = Path()
      ..moveTo(10, -50)
      ..lineTo(110, -50)
      ..lineTo(110, -30)
      ..cubicTo(70, -22, 40, -14, 10, 2)
      ..close();
    c
      ..oval(center, 5.8, 5.8, const Color(0xFF060304))
      ..ring(center, 14.5, 2, const Color(0xFF050203))
      ..fill(lid, const Color(0x801E060A))
      ..oval(center + Offset(5 * side, -5), 3.6, 2.6, const Color(0xFFFFFFFF))
      ..oval(center + Offset(-5 * side, 6), 1.6, 1.6, const Color(0x99FFFFFF))
      ..restore();
    if (isGlowing) c.glow(center, 52, const Color(0x993CFFAA), glow);
  }

  void _beard(InkCanvas c, double t, double wind) => c.scoped(() {
    c.translate(const Offset(0, 24));
    double wave(double k, double size) =>
        sin(t * 3.2 + k) * size * (0.35 + wind);
    final blow = 135 * wind;
    const length = 372.0;
    final base = Path()
      ..moveTo(-93, 6)
      ..cubicTo(-84, 56, -40, 72, 0, 66)
      ..cubicTo(40, 72, 84, 56, 93, 6)
      ..cubicTo(
        106,
        130,
        62 - blow * 0.42,
        230,
        -4 - blow * 0.9 + wave(0, 20),
        length - 60 + wave(1, 12),
      )
      ..cubicTo(-54 - blow * 0.6, length - 110, -118, 160, -93, 6)
      ..close();
    c.fillShader(
      base,
      linearShader(const Offset(0, 50), Offset(-blow, length), const [
        Color(0xFF0B080C),
        Color(0xFF1C1720),
        Color(0xFF120D14),
      ]),
    );
    for (var i = 0; i < 84; i++) {
      final u = (i * 0.618) % 1;
      final edge = (u * 2 - 1).abs();
      final r = scatter(i);
      final x = lerp(-86, 86, u);
      final top = lerp(66, 20, pow(edge, 2.4).toDouble());
      final endX =
          lerp(-54, 60, u) * 0.62 -
          blow * (1 + r * 0.22) +
          wave(u * 2.4 + r, 26);
      final lock = bezier(
        Offset(x * 1.04, top - 4 - scatter(i + 17) * 16 * edge),
        Offset(x * 1.14, 150),
        Offset(lerp(x, endX, 0.42) + wave(u * 2.4, 12), 248),
        Offset(endX, length - 34 * r - 46 * edge),
        16,
      );
      c.brush(
        lock,
        lerp(7, 15, scatter(i + 9)),
        i % 5 == 0
            ? const Color(0xFF3A3440)
            : i % 3 != 0
            ? const Color(0xFF0D0A0F)
            : const Color(0xFF1D1821),
        0.02,
        0.02,
      );
      if (i % 4 != 0) continue;
      c.brush(
        [for (final point in lock) point + const Offset(2.5, 0)],
        2.2,
        u > 0.72
            ? const Color(0xBFFFDA96)
            : u < 0.25
            ? const Color(0x996EFFC8)
            : const Color(0x80AAA5BE),
        0.05,
      );
    }
    c
      ..brush(
        bezier(
          const Offset(-26, 72),
          const Offset(-10, 82),
          const Offset(10, 82),
          const Offset(26, 71),
        ),
        9,
        const Color(0xFF3A0C10),
        0.3,
        0.1,
      )
      ..brush(
        bezier(
          const Offset(-16, 82),
          const Offset(-6, 89),
          const Offset(8, 89),
          const Offset(17, 81),
        ),
        5,
        const Color(0xFFA24A3C),
        0.2,
        0.1,
      );
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 9; i++) {
        final q = i / 8;
        c.brush(
          bezier(
            Offset(side * 2, 60 + q * 5),
            Offset(side * (30 + q * 6), lerp(50, 66, q)),
            Offset(side * (66 + q * 8), lerp(62, 92, q)),
            Offset(
              side * (94 + q * 16) - blow * 0.12 * (side > 0 ? 1 : 0.5),
              lerp(96, 176, q) + wave(i * 0.3 + side, 7),
            ),
          ),
          lerp(8, 12, scatter(i)),
          i == 2
              ? const Color(0xFF3C3540)
              : i.isOdd
              ? const Color(0xFF0D0A0F)
              : const Color(0xFF1B161E),
          0.55,
          0.02,
        );
      }
    }
    c.brush(
      bezier(
        const Offset(5, 58),
        const Offset(32, 50),
        const Offset(66, 62),
        const Offset(92, 92),
      ),
      2,
      const Color(0xB3FFDA96),
    );
  });

  // ---- Thanh Long đao: gốc tại tay nắm, lưỡi về phía +x

  static final _bladeShape = Path()
    ..moveTo(80, -9)
    ..cubicTo(92, -20, 104, -40, 132, -48)
    ..cubicTo(150, -53, 168, -46, 182, -30)
    ..cubicTo(172, -32, 164, -28, 160, -21)
    ..cubicTo(168, -20, 172, -14, 171, -8)
    ..cubicTo(160, 2, 140, 16, 118, 20)
    ..cubicTo(102, 22, 88, 16, 80, 9)
    ..close();

  void blade(
    InkCanvas c,
    Offset grip,
    double angle,
    double t, {
    double glow = 0,
    bool isClose = false,
  }) => c.scoped(() {
    final sway = sin(t * 7) * 4;
    c
      ..translate(grip)
      ..rotate(angle)
      ..glow(const Offset(130, -10), 95, const Color(0xBF28DC8C), glow)
      ..glow(const Offset(60, 0), 60, const Color(0x5928DC8C), glow);
    for (var i = 0; i < 5; i++) {
      c.brush(
        bezier(
          const Offset(70, 6),
          Offset(66 + sway * 0.4, 18),
          Offset(60 + sway + i * 2, 26),
          Offset(56 + sway * 1.6 + i * 4.5, 40 - (i - 2).abs() * 3),
          8,
        ),
        5,
        i.isOdd ? const Color(0xFFE2493A) : const Color(0xFF8E1A1C),
        0.7,
        0.15,
      );
    }
    c
      ..oval(const Offset(70, 5), 4, 4, const Color(0xFFE9BD62))
      ..ring(const Offset(70, 5), 4, 1.4, outline)
      ..layer(layers[isClose ? 'dao6' : 'dao4_4']);
    if (glow > 0) {
      c.scoped(() {
        c
          ..isAdditive = true
          ..alpha = glow * 0.3
          ..fill(_bladeShape, const Color(0xFF2FD890));
      });
    }
  });

  // ---- Rồng xanh: dải vảy vẽ sẵn uốn theo đường cong

  /// Thân rồng đi theo [path] (0-1), chỉ phần từ [from] tới [to] đang hiện.
  void dragon(
    InkCanvas c,
    Offset Function(double) path,
    double from,
    double to,
    double width,
    double t, {
    double? facing,
  }) {
    if (to - from < 0.02) return;
    const steps = 140;
    final points = <Offset>[];
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i <= steps; i++) {
      final point = path(lerp(from, to, i / steps));
      if (i > 0) total += (point - points.last).distance;
      points.add(point);
      lengths.add(total);
    }
    final z = width / 34;
    final head = points[steps];
    final headAngle = (head - points[steps - 3]).direction;
    final flip = facing ?? (cos(headAngle) < 0 ? -1.0 : 1.0);

    final count = max(8, min(200, (total / (width * 0.25)).ceil()));
    final body = <Offset>[];
    final along = <double>[];
    var j = 0;
    for (var i = 0; i < count; i++) {
      final s = (i + 0.5) / count * total;
      while (j < steps - 1 && lengths[j + 1] < s) {
        j++;
      }
      final gap = lengths[j + 1] - lengths[j];
      body.add(
        Offset.lerp(
          points[j],
          points[j + 1],
          clamp01((s - lengths[j]) / (gap == 0 ? 1 : gap)),
        )!,
      );
      along.add(s);
    }
    double angleAt(int i) =>
        (body[min(count - 1, i + 2)] - body[max(0, i - 2)]).direction;
    double thickness(double u) =>
        min(1, 0.07 + u * 1.9) * (u > 0.9 ? lerp(1, 0.86, (u - 0.9) * 10) : 1);

    void leg(int i, {required bool isFar}) {
      final size = z * thickness(i / count) * 0.95;
      c.scoped(() {
        c
          ..translate(body[i])
          ..rotate(angleAt(i))
          ..scale(size, size * flip)
          ..rotate(
            isFar ? 1.5 + sin(t * 4 + i) * 0.2 : 0.9 + sin(t * 4 + i + 2) * 0.2,
          )
          ..fillShader(
            _thigh,
            linearShader(const Offset(0, -20), const Offset(0, 20), const [
              Color(0xFF4DD39B),
              Color(0xFF14694D),
            ]),
          )
          ..stroke(_thigh, 3, _dragonInk)
          ..layer(layers['claw'], const Offset(48, 0));
      });
    }

    final legs = [(0.42 * count).floor(), (0.74 * count).floor()];
    for (final i in legs) {
      leg(i, isFar: true);
    }
    var nextFin = 0.0;
    for (var i = (count * 0.04).floor(); i < count * 0.97; i++) {
      if (along[i] < nextFin) continue;
      final size = z * thickness(i / count);
      nextFin = along[i] + size * 38;
      c.scoped(() {
        c
          ..translate(body[i])
          ..rotate(angleAt(i))
          ..scale(size, size * flip)
          ..translate(const Offset(0, -28))
          ..rotate(sin(t * 6 - i * 0.12) * 0.09)
          ..layer(layers['fin']);
      });
    }
    _scaleRibbon(c, body, along, z, flip, angleAt, thickness);
    for (final i in legs) {
      leg(min(count - 1, i + (count * 0.03).ceil()), isFar: false);
    }

    c.scoped(() {
      c
        ..translate(body.first)
        ..rotate(angleAt(0))
        ..scale(z, z * flip)
        ..fillShader(
          _tail,
          linearShader(Offset.zero, const Offset(-60, 0), const [
            Color(0xFF2FAE80),
            Color(0xFFD8F58A),
            Color(0xFFFFF6C0),
          ]),
        )
        ..stroke(_tail, 3, _dragonInk);
    });
    c.scoped(() {
      c
        ..translate(head)
        ..rotate(headAngle)
        ..scale(z * 1.25, z * 1.25 * flip);
      _dragonHead(c, t);
    });
  }

  static const _dragonInk = Color(0xFF06231C);

  static final _thigh = Path()
    ..moveTo(50, -10)
    ..quadraticBezierTo(20, -26, -4, -20)
    ..arcTo(
      Rect.fromCircle(center: const Offset(-2, 0), radius: 21),
      -1.7,
      -(2 * pi - 3.4),
      false,
    )
    ..quadraticBezierTo(26, 20, 50, 11);

  static final _tail = Path()
    ..moveTo(12, -4)
    ..cubicTo(-20, -30, -40, -16, -74, -34)
    ..cubicTo(-58, -10, -60, 0, -82, 8)
    ..cubicTo(-52, 8, -46, 18, -50, 34)
    ..cubicTo(-30, 14, -10, 16, 12, 4)
    ..close();

  /// Toàn thân là một lưới tam giác, nên chỉ tốn một lệnh vẽ.
  void _scaleRibbon(
    InkCanvas c,
    List<Offset> body,
    List<double> along,
    double z,
    double flip,
    double Function(int) angleAt,
    double Function(double) thickness,
  ) {
    const texelsPerPoint = 1.6;
    const halfHeight = 75.0;
    final positions = <Offset>[];
    final texture = <Offset>[];
    for (final (i, point) in body.indexed) {
      final half = halfHeight * z * thickness(i / body.length) * flip;
      final normal = Offset.fromDirection(angleAt(i) + pi / 2) * half;
      final u = along[i] / z * texelsPerPoint;
      positions
        ..add(point - normal)
        ..add(point + normal);
      texture
        ..add(Offset(u, 0))
        ..add(Offset(u, halfHeight * 2 * texelsPerPoint));
    }
    final mesh = Vertices(
      VertexMode.triangleStrip,
      positions,
      textureCoordinates: texture,
    );
    c.vertices(mesh, _scales);
    mesh.dispose();
  }

  void _dragonHead(InkCanvas c, double t) {
    double sway(double k, double size) => sin(t * 5 + k) * size;
    final upper = bezier(
      const Offset(100, -16),
      Offset(150, -60 + sway(0, 14)),
      Offset(170, 10 + sway(1, 16)),
      Offset(226, -30 + sway(2, 24)),
      18,
    );
    final lower = bezier(
      const Offset(112, -14),
      Offset(140, 30 + sway(1, 12)),
      Offset(90, 70 + sway(2, 16)),
      Offset(130, 110 + sway(3, 22)),
      18,
    );
    const whisker = Color(0xFFE9FFB0);
    c
      ..brush(upper, 7, _dragonInk, 0.6)
      ..layer(layers['dhead'])
      ..brush(lower, 8, _dragonInk, 0.6)
      ..brush(lower, 4, whisker, 0.6)
      ..brush(upper, 3.6, whisker, 0.6)
      ..glow(const Offset(45, -20), 34, const Color(0xCCFFC83C), 0.9);
  }

  // ---- Toàn thân, gốc ở mặt đất dưới chân

  static const _gold = Color(0xFFEEC066);
  static const _goldDark = Color(0xFF8A5420);

  void figure(InkCanvas c, QuanVuPose p, double t, {double wind = 0}) =>
      c.scoped(() {
        final hip = Offset(0, -92 + p.crouch);
        Offset body(double x, double y) => hip + rotated(x, y, p.lean);
        double wave(double k, [double size = 1]) =>
            sin(t * (5 + wind * 4) + k) * size * (1 + wind);

        _cloak(c, p, t, hip, body, wave, wind);

        final along = Offset.fromDirection(p.blade);
        final backShoulder = body(-16, -50);
        final frontShoulder = body(16, -49);
        final backHand = _within(backShoulder, p.grip - along * 26);
        final frontHand = _within(frontShoulder, p.grip + along * 14);
        final backElbow = solveJoint(backShoulder, backHand, 34, 34, 1);
        _limb(c, 'h_ua1', backShoulder, backElbow);
        _limb(c, 'h_fa1', backElbow, backHand);

        final backKnee = _leg(c, hip, -8, p.backFoot, isBack: true);
        final frontKnee = _leg(c, hip, 8, p.frontFoot, isBack: false);
        _skirt(c, p, t, body, wave, backKnee, frontKnee);

        c.scoped(() {
          c
            ..translate(hip)
            ..rotate(p.lean)
            ..layer(layers['h_body'])
            ..translate(const Offset(-17, -50))
            ..scale(-0.86, 0.86)
            ..layer(layers['h_paul']);
        });

        void hand(Offset at) => c.scoped(() {
          c
            ..translate(at)
            ..rotate(p.blade + pi / 2)
            ..layer(layers['h_hand']);
        });
        blade(c, p.grip, p.blade, t + p.sweep * 0.4, glow: p.glow);
        hand(backHand);

        final frontElbow = solveJoint(frontShoulder, frontHand, 34, 34, 1);
        _limb(c, 'h_ua0', frontShoulder, frontElbow);
        _limb(c, 'h_fa0', frontElbow, frontHand);
        c.scoped(() {
          c
            ..translate(frontShoulder)
            ..rotate(p.lean + 0.12)
            ..scale(1.06)
            ..layer(layers['h_paul']);
        });

        c.scoped(() {
          c
            ..translate(body(7, -67))
            ..rotate(p.lean * 0.5 + p.head)
            ..scale(1.12);
          _smallHead(c, p, wave);
        });
        hand(frontHand);
      });

  /// Tay không với quá tầm.
  static Offset _within(Offset shoulder, Offset hand) {
    const reach = 67.0;
    final delta = hand - shoulder;
    return delta.distance > reach
        ? shoulder + delta * (reach / delta.distance)
        : hand;
  }

  void _limb(InkCanvas c, String layer, Offset from, Offset to) => c.scoped(() {
    c
      ..translate(from)
      ..rotate((to - from).direction)
      ..layer(layers[layer]);
  });

  Offset _leg(
    InkCanvas c,
    Offset hip,
    double x,
    Offset foot, {
    required bool isBack,
  }) {
    final top = hip + Offset(x, -2);
    final ankle = foot - const Offset(0, 10);
    final knee = solveJoint(top, ankle, 46, 44, -1);
    final layer = isBack ? '1' : '0';
    _limb(c, 'h_th$layer', top, knee);
    _limb(c, 'h_sh$layer', knee, ankle);
    c.layer(layers['h_ft'], foot);
    return knee;
  }

  void _cloak(
    InkCanvas c,
    QuanVuPose p,
    double t,
    Offset hip,
    Offset Function(double, double) body,
    double Function(double, [double]) wave,
    double wind,
  ) {
    const folds = 9;
    final v = p.sweep + wind * 0.55;
    final cx = -36 - v * 52;
    final cy = -8 - v.abs() * 46;
    final left = body(-15, -60);
    final right = body(12, -62);
    final hem = [
      for (var i = 0; i <= folds; i++)
        if (i / folds case final u)
          Offset(
            lerp(hip.dx + cx - 32, min(hip.dx + 14, hip.dx + cx + 64), u) +
                wave(u * 4, 3),
            cy +
                sin(u * pi * 3.5 + t * 3) * 5 +
                u * lerp(4, -6, v.abs()) +
                wave(u * 5 + 1, 2.5),
          ),
    ];
    final c1 = left + Offset(-38 - v * 14, 22);
    final c2 = Offset(hip.dx + cx - 22, hip.dy + 6);
    void hemInto(Path path) {
      for (var i = 1; i <= folds; i++) {
        final middle = (hem[i - 1] + hem[i]) / 2;
        path.quadraticBezierTo(
          middle.dx,
          middle.dy + (i.isOdd ? 6 : -4),
          hem[i].dx,
          hem[i].dy,
        );
      }
    }

    final side = Path()
      ..moveTo(left.dx, left.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, hem[0].dx, hem[0].dy);
    hemInto(side);
    side.lineTo(right.dx, right.dy);
    final shape = Path.from(side)..close();
    final edge = Path()..moveTo(hem[0].dx, hem[0].dy);
    hemInto(edge);

    c
      ..fillShader(
        shape,
        linearShader(
          Offset(hip.dx + cx - 30, 0),
          Offset(hip.dx + 24, 0),
          const [
            Color(0xFF1B7355),
            Color(0xFF0F4A39),
            Color(0xFF0A2F27),
            Color(0xFF061F1B),
          ],
        ),
      )
      ..save()
      ..canvas.clipPath(shape);
    for (var i = 0; i < folds; i++) {
      final u = (i + 0.5) / folds;
      final end = hem[i];
      final start = Offset(
        lerp(left.dx, right.dx, u),
        lerp(left.dy, right.dy, u) + 6,
      );
      c.brush(
        bezier(
          start,
          Offset(lerp(c1.dx, start.dx, u) + 4, c1.dy + 10),
          Offset(lerp(c2.dx + 4, end.dx, u), c2.dy),
          end + const Offset(5, 4),
          10,
        ),
        i.isOdd ? 11 : 7,
        i.isOdd ? const Color(0x8C021414) : const Color(0x4D50DCA5),
        0.1,
        1,
      );
    }
    c
      ..stroke(edge, 9, _goldDark)
      ..stroke(edge, 4.5, _gold)
      ..restore()
      ..stroke(side, 2.6, outline);
  }

  void _skirt(
    InkCanvas c,
    QuanVuPose p,
    double t,
    Offset Function(double, double) body,
    double Function(double, [double]) wave,
    Offset backKnee,
    Offset frontKnee,
  ) {
    const folds = 6;
    final foot = (p.backFoot, p.frontFoot);
    final xl =
        min(min(foot.$1.dx, foot.$2.dx), backKnee.dx) - 17 - p.sweep * 13;
    final xr = max(max(foot.$1.dx * 0.6, foot.$2.dx * 0.8), frontKnee.dx) + 15;
    final hemY = min(-20.0, (foot.$1.dy + foot.$2.dy) / 2 - 22);
    final waistLeft = body(-20, 2);
    final waistRight = body(21, 2);
    final hem = [
      for (var i = 0; i <= folds; i++)
        Offset(
          lerp(xl, xr, i / folds) + wave(i * 0.8, 2),
          hemY + (i.isOdd ? 9 : 2) + sin(t * 4 + i) * 1.5 - i / folds * 3,
        ),
    ];
    final shape = Path()
      ..moveTo(waistLeft.dx, waistLeft.dy)
      ..quadraticBezierTo(
        xl + 6,
        lerp(waistLeft.dy, hemY, 0.45),
        hem[0].dx,
        hem[0].dy,
      );
    for (var i = 1; i <= folds; i++) {
      shape.quadraticBezierTo(
        (hem[i - 1].dx + hem[i].dx) / 2,
        max(hem[i - 1].dy, hem[i].dy) + 4,
        hem[i].dx,
        hem[i].dy,
      );
    }
    shape
      ..quadraticBezierTo(
        xr + 3,
        lerp(waistRight.dy, hemY, 0.45),
        waistRight.dx,
        waistRight.dy,
      )
      ..close();
    c
      ..fillShader(
        shape,
        linearShader(Offset(xl, 0), Offset(xr, 0), const [
          Color(0xFF0C3D30),
          Color(0xFF1C6F54),
          Color(0xFF39A67E),
          Color(0xFF1A6A50),
        ]),
      )
      ..save()
      ..canvas.clipPath(shape);
    for (var i = 0; i <= folds; i++) {
      final start = Offset.lerp(waistLeft, waistRight, i / folds)!;
      c.brush(
        bezier(
          start,
          Offset(start.dx, lerp(start.dy, hemY, 0.3)),
          Offset(hem[i].dx, lerp(start.dy, hemY, 0.6)),
          hem[i] + const Offset(0, 4),
          8,
        ),
        i.isOdd ? 9 : 6,
        i.isOdd ? const Color(0x80001616) : const Color(0x388CFFCD),
        0.1,
        1,
      );
    }
    _medal(c, Offset(lerp(xl, xr, 0.14), hemY - 12), 7);
    _medal(c, Offset(lerp(xl, xr, 0.9), hemY - 14), 6.5);
    c
      ..stroke(shape, 8, _goldDark)
      ..stroke(shape, 4.6, _gold)
      ..restore()
      ..stroke(shape, 2.3, outline);

    final panelLeft = body(-3, 4);
    final panelRight = body(14, 4);
    final mb = lerp(xl, xr, 0.5);
    final mc = lerp(xl, xr, 0.8);
    final panel = Path()
      ..moveTo(panelLeft.dx, panelLeft.dy)
      ..lineTo(mb, hemY - 1)
      ..quadraticBezierTo((mb + mc) / 2, hemY + 11, mc, hemY - 3)
      ..lineTo(panelRight.dx, panelRight.dy)
      ..close();
    c
      ..fillShader(
        panel,
        linearShader(Offset(0, panelLeft.dy), Offset(0, hemY), const [
          Color(0xFF8E1F1E),
          Color(0xFFD2453A),
          Color(0xFF7A1A1C),
        ]),
      )
      ..save()
      ..canvas.clipPath(panel);
    c.stroke(panel, 4.5, _gold);
    _medal(
      c,
      Offset((mb + mc) / 2 - 1, lerp(panelLeft.dy, hemY, 0.62)),
      7.5,
      const Color(0xF2FFD98A),
    );
    c
      ..restore()
      ..stroke(panel, 2, outline);

    for (final (from, to, shift) in [
      (
        waistLeft,
        Offset(lerp(xl, xr, 0.2), lerp(waistLeft.dy, hemY, 0.55)),
        4.0,
      ),
      (
        body(12, 3),
        Offset(lerp(xl, xr, 0.9), lerp(waistRight.dy, hemY, 0.5)),
        2.0,
      ),
    ]) {
      c.scoped(() {
        c
          ..translate(from + Offset(shift, 0))
          ..rotate((to - from).direction)
          ..layer(layers['h_tas']);
      });
    }
  }

  void _smallHead(
    InkCanvas c,
    QuanVuPose p,
    double Function(double, [double]) wave,
  ) {
    final v = p.sweep;
    for (final (drop, color) in const [
      (6.0, Color(0xFF0F4A39)),
      (0.0, Color(0xFF2F9A72)),
    ]) {
      final ribbon = bezier(
        const Offset(-17, -26),
        Offset(-34, -34 + drop * 0.5 + wave(drop, 4)),
        Offset(-40 - v * 12, -14 + drop + wave(drop + 1, 6)),
        Offset(-52 - v * 30, -10 + drop - v * 18 + wave(drop, 5)),
        12,
      );
      c
        ..brush(ribbon, 9, outline, 0.9, 0.9)
        ..brush(ribbon, 6, color, 0.9, 0.9);
    }
    c
      ..layer(layers['h_head'])
      ..glow(const Offset(5, -15), 13, const Color(0xF250FFB4), p.glow);

    final bx = -v * 24 + wave(0, 2.5);
    final by = 42 - v.abs() * 12;
    final base = Path()
      ..moveTo(-13, -8)
      ..quadraticBezierTo(2, -2, 16, -8)
      ..cubicTo(17, 8, 10 + bx * 0.6, by * 0.7, 4 + bx, by)
      ..cubicTo(-7 + bx * 0.5, by * 0.6, -14, 10, -13, -8)
      ..close();
    const hair = Color(0xFF0B080C);
    c.fill(base, const Color(0xFF0D090E));
    for (var i = 0; i < 15; i++) {
      final u = i / 14;
      final x = lerp(-12, 15, u);
      final end = Offset(
        lerp(-6, 10, u) * 0.6 +
            4 +
            bx * (1 + scatter(i) * 0.3) +
            wave(u * 2, 2),
        by * (0.8 + scatter(i + 3) * 0.35),
      );
      c.brush(
        bezier(
          Offset(x, -6 + sin(u * 3.1) * 3),
          Offset(x * 1.08, 10),
          Offset(lerp(x, end.dx, 0.5), by * 0.6),
          end,
          9,
        ),
        3.2,
        i % 4 == 1
            ? const Color(0xFF4A424F)
            : i.isOdd
            ? const Color(0xFF17121A)
            : hair,
        0.5,
        0.05,
      );
    }
    c
      ..brush(
        bezier(
          const Offset(14, -4),
          const Offset(16, 6),
          Offset(9 + bx * 0.5, by * 0.6),
          Offset(5 + bx, by * 0.95),
          9,
        ),
        1,
        const Color(0xBFFFDC96),
        0.2,
      )
      ..brush(
        bezier(
          const Offset(7, -5),
          const Offset(1, -6),
          const Offset(-5, 0),
          const Offset(-10, 9),
          8,
        ),
        3.4,
        hair,
        0.6,
        0.05,
      )
      ..brush(
        bezier(
          const Offset(10, -5),
          const Offset(14, -5),
          const Offset(16, 0),
          Offset(15 + bx * 0.2, 9),
          8,
        ),
        3,
        hair,
        0.6,
        0.05,
      );
  }

  static final _swirl = Path()
    ..moveTo(0, 0)
    ..cubicTo(10, -2, 18, -8, 16, -16)
    ..cubicTo(14, -23, 4, -22, 5, -15)
    ..cubicTo(6, -10, 12, -11, 11, -15)
    ..moveTo(4, -24)
    ..cubicTo(-4, -22, -8, -16, -7, -10);

  void _medal(
    InkCanvas c,
    Offset at,
    double radius, [
    Color color = const Color(0xCCF6CF7A),
  ]) => c.scoped(() {
    c
      ..translate(at)
      ..scale(radius / 30)
      ..ring(Offset.zero, 30, 2, color)
      ..ring(Offset.zero, 26, 2, color);
    for (var i = 0; i < 4; i++) {
      c
        ..rotate(pi / 2)
        ..stroke(_swirl, 2.2, color);
    }
    c.oval(Offset.zero, 3.5, 3.5, color);
  });
}

/// Ma trận đơn vị cho [ImageShader].
abstract final class Matrix4Identity {
  static final storage = Float64List.fromList(const [
    1, 0, 0, 0, //
    0, 1, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1,
  ]);
}
