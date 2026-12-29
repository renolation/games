import 'dart:math';
import 'dart:ui';

import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../../core/drawing/ink/ink_math.dart';
import '../ink_effects.dart';
import 'quan_vu_art.dart';
import 'quan_vu_pose.dart';

/// Đoạn diễn Thanh Long Trảm: ánh mắt, trăng và rồng, rồi một nhát chém. Vẽ
/// trong khung [size]; [render] là hàm thuần theo thời gian.
class QuanVuFilm {
  QuanVuFilm(this._art);

  final QuanVuArt _art;
  final _title = [
    for (final word in const ['Thanh', 'Long', 'Trảm'])
      InkText(
        word,
        style: AppTextStyles.display(82),
        outlines: const [
          (22, Color(0xFF03100F)),
          (11, Color(0xFF17855F)),
          (5, Color(0xFF04211B)),
        ],
        gradient: const [
          Color(0xFFFFFEF0),
          Color(0xFFFFE48F),
          Color(0xFFE39A2E),
          Color(0xFFFFE9A0),
        ],
      ),
  ];

  static const size = Size(390, 844);
  static const duration = 3.86;

  /// Cảnh một hết ở [_moonAt], cảnh hai hết ở [_cutAt].
  static const _moonAt = 1.1;
  static const _cutAt = 2.55;

  static const _width = 390.0;
  static const _height = 844.0;
  static const _center = Offset(195, 422);
  static final _bounds = Rect.fromLTWH(-60, -60, _width + 120, _height + 120);

  void dispose() {
    for (final word in _title) {
      word.dispose();
    }
  }

  void render(Canvas canvas, double t) {
    final recorder = PictureRecorder();
    final (bloom, vignette) = _scene(InkCanvas(Canvas(recorder)), t);
    final picture = recorder.endRecording();
    canvas.drawPicture(picture);
    _finish(canvas, picture, bloom, vignette);
    picture.dispose();

    final c = InkCanvas(canvas);
    _wipe(c, t, _moonAt);
    _wipe(c, t, _cutAt);
    final fadeIn = 1 - progress(t, 0, 0.12);
    if (fadeIn > 0) {
      c.rect(_bounds, const Color(0xFF020A0A).withValues(alpha: fadeIn));
    }
    final flash = progress(t, duration - 0.16, duration);
    if (flash > 0) {
      c.rect(_bounds, const Color(0xFFD9FFE9).withValues(alpha: flash));
    }
  }

  (double bloom, double vignette) _scene(InkCanvas c, double t) {
    if (t < _moonAt) {
      _eyesScene(c, t);
      return (0.4, 0.45);
    }
    if (t < _cutAt) {
      _moonScene(c, t);
      return (0.36, 0.62);
    }
    _cutScene(c, t);
    return (0.38, 0.58);
  }

  // ---- Cảnh 1: ánh mắt

  void _eyesScene(InkCanvas c, double t) {
    c.rectShader(
      _bounds,
      linearShader(Offset.zero, const Offset(0, _height), const [
        Color(0xFF020A0A),
        Color(0xFF062420),
        Color(0xFF020A0A),
      ]),
    );
    final open = easeOutStrong(progress(t, 0.04, 0.34));
    final grow = easeIn(progress(t, _moonAt - 0.14, _moonAt));
    final half = lerp(118, _height * 0.8, grow) * open;
    final fire = pulse(t, 0.46, 0.62, 0.8, 1.05);
    InkEffects.speedLines(
      c,
      t,
      count: 34,
      color: const Color(0xFF1FAE7C),
      strength: 0.55 * open,
      center: _center,
      inner: 130,
    );
    final top = 422 - half;
    final bottom = 422 + half;
    final band = Path()
      ..moveTo(-14, top + 34)
      ..lineTo(404, top - 26)
      ..lineTo(404, bottom - 34)
      ..lineTo(-14, bottom + 26)
      ..close();
    final drift = 195 + lerp(24, -10, t);
    c.scoped(() {
      c.canvas.clipPath(band);
      c
        ..rect(_bounds, const Color(0xFF0D2C29))
        ..scoped(() {
          c
            ..translate(Offset(drift, 440))
            ..scale(lerp(1.96, 2.16, easeOut(progress(t, 0, _moonAt))))
            ..rotate(-0.045);
          _art.bust(
            c,
            t,
            wind: 0.55,
            openEyes: easeOutBack(progress(t, 0.36, 0.52)),
            glow: progress(t, 0.46, 0.6),
            isClose: true,
          );
          if (fire > 0) _eyeFire(c, t, fire);
        })
        ..rectShader(
          Rect.fromLTRB(0, top - 40, _width, bottom + 40),
          linearShader(Offset(0, top), Offset(0, bottom), const [
            Color(0xBF00080A),
            Color(0x0000080A),
            Color(0x0000080A),
            Color(0x0000080A),
            Color(0xBF00080A),
          ]),
        );
    });
    c
      ..stroke(band, 9, const Color(0xFF5A2F0E))
      ..stroke(band, 4, const Color(0xFFF0C564))
      ..stroke(band, 1.2, const Color(0xFFFFF6CF));
    final f = progress(t, 0.5, 0.95);
    if (f < 1) {
      InkEffects.flare(
        c,
        Offset(drift + 114, 404),
        150 * (0.5 + f * 0.7),
        sin(f * pi) * 0.95,
      );
    }
  }

  void _eyeFire(InkCanvas c, double t, double strength) {
    const colors = [
      Color(0x8C149664),
      Color(0x803CF0A0),
      Color(0x99A0FFD2),
      Color(0x8CFFFFFF),
    ];
    for (final side in const [-1.0, 1.0]) {
      c.scoped(() {
        c
          ..translate(Offset(side * 54, -12))
          ..scale(side, 1)
          ..isAdditive = true;
        for (var i = 0; i < 4; i++) {
          c.brush(
            bezier(
              const Offset(4, 0),
              Offset(30, -8 - i * 3),
              Offset(60 + i * 8, -16 - i * 4 + sin(t * 20 + i) * 5),
              Offset(
                (96 + i * 16) * strength,
                -44 - i * 9 + sin(t * 17 + i * 2) * 7,
              ),
              10,
            ),
            10.0 - i * 2,
            colors[i],
            0.6,
          );
        }
      });
    }
  }

  // ---- Cảnh 2: Quan Vũ, trăng và rồng

  static final _dragonPath = [
    ...bezier(
      const Offset(520, 760),
      const Offset(360, 560),
      const Offset(150, 760),
      const Offset(44, 600),
      30,
    ),
    ...bezier(
      const Offset(44, 600),
      const Offset(-52, 452),
      const Offset(118, 380),
      const Offset(46, 262),
      30,
    ).skip(1),
    ...bezier(
      const Offset(46, 262),
      const Offset(-6, 150),
      const Offset(50, 66),
      const Offset(196, 84),
      30,
    ).skip(1),
  ];

  void _moonScene(InkCanvas c, double t) {
    const start = _moonAt;
    final layers = _art.layers;
    final e = easeOut(progress(t, _moonAt, _cutAt));
    void cloud(
      int kind,
      Offset at,
      double scale,
      double speed,
      double strength,
    ) => c.scoped(() {
      c
        ..alpha = strength
        ..translate(at + Offset((t - start) * speed, 0))
        ..scale(scale)
        ..layer(layers['cl$kind']);
    });

    c.scoped(() {
      c
        ..translate(_center)
        ..scale(lerp(1.14, 1, e))
        ..translate(-_center)
        ..layer(layers['night'])
        ..layer(layers['moon'], Offset(238, lerp(262, 236, e)));
      cloud(0, const Offset(300, 330), 0.8, -26, 0.85);
      cloud(1, const Offset(40, 250), 0.7, 18, 0.8);
      final d = easeInOut(progress(t, start, start + 0.95));
      c.glow(Offset(60, lerp(700, 240, d)), 230, const Color(0x8028DC96));
      _art.dragon(
        c,
        (q) =>
            pointOn(_dragonPath, q) +
            Offset(sin(q * 18 - t * 5) * 5, cos(q * 15 - t * 4) * 6),
        clamp01(d - 0.98),
        d,
        27,
        t,
      );
      cloud(1, const Offset(330, 520), 1, -34, 0.8);
      cloud(2, const Offset(20, 640), 0.9, 26, 0.9);
      c.scoped(() {
        c
          ..translate(Offset(lerp(196, 190, e), lerp(520, 470, e)))
          ..rotate(lerp(-0.07, 0.02, e))
          ..scale(0.88)
          ..glow(const Offset(40, -60), 330, const Color(0x29FFD682));
        _art.bust(c, t, wind: 1.15, glow: 0.8);
      });
      final rise = easeOutBack(progress(t, start + 0.18, start + 0.6));
      final gripY = lerp(780, 548, rise);
      c
        ..scoped(() {
          c
            ..translate(Offset(322, gripY))
            ..scale(2.55);
          _art.blade(
            c,
            const Offset(4, 0),
            -1.46,
            t,
            glow: 0.35 + 0.65 * progress(t, start + 0.55, start + 0.9),
            isClose: true,
          );
        })
        ..scoped(() {
          c
            ..translate(Offset(326, gripY + 4))
            ..scale(0.8)
            ..layer(layers['fist']);
        });
      cloud(2, const Offset(250, 830), 1.25, -40, 1);
      cloud(2, const Offset(60, 850), 1.2, 30, 1);
      c.scoped(() {
        c
          ..isAdditive = true
          ..rectShader(
            _bounds,
            linearShader(const Offset(340, 60), const Offset(60, 800), const [
              Color(0x21FFE296),
              Color(0x05FFE296),
              Color(0x1A28DC96),
            ]),
          );
      });
      InkEffects.embers(c, t, 60, const [
        InkEffects.jade,
        InkEffects.gold,
        Color(0xFFF6F1DC),
        Color(0xFF39D694),
      ]);
    });
    final q = progress(t, start + 0.62, start + 1.1);
    InkEffects.flare(c, Offset(345, lerp(250, 150, q)), 170, sin(q * pi));
  }

  // ---- Cảnh 3: lao tới, một nhát chém, tên chiêu

  static final _leap = bezier(
    const Offset(-190, 900),
    const Offset(-120, 330),
    const Offset(60, 330),
    const Offset(268, 470),
    40,
  );
  static final _cut = bezier(
    const Offset(24, 96),
    const Offset(350, 60),
    const Offset(500, 430),
    const Offset(286, 850),
    46,
  );

  void _cutScene(InkCanvas c, double t) {
    final time = t - _cutAt;
    final k = progress(time, 0, 1.25);
    c
      ..rectShader(
        _bounds,
        linearShader(Offset.zero, const Offset(_width, _height), const [
          Color(0xFF0D4A40),
          Color(0xFF062A27),
          Color(0xFF020C0D),
        ]),
      )
      ..glow(Offset(lerp(230, 150, k), 430), 420, const Color(0x8C28C88C));
    for (var i = 0; i < 4; i++) {
      c.scoped(() {
        c
          ..alpha = 0.7
          ..translate(
            Offset((i * 210 - t * (260 + i * 60)) % 900 - 250, 130 + i * 200),
          )
          ..scale(1.2, 0.7)
          ..layer(_art.layers['cl${1 + i % 2}']);
      });
    }
    InkEffects.speedLines(
      c,
      t,
      count: 64,
      color: const Color(0xFF4FE0A4),
      strength: 0.6,
      center: const Offset(150, 470),
      inner: 190,
    );
    final shake = time > 0.34 && time < 0.7
        ? (1 - progress(time, 0.34, 0.7)) * 9
        : 0.0;
    c.scoped(() {
      c.translate(Offset(sin(t * 80), cos(t * 67)) * shake);
      final d = easeOut(progress(time, 0.3, 0.95));
      if (d > 0) {
        c.scoped(() {
          c.alpha = 0.92;
          _art.dragon(
            c,
            (q) =>
                pointOn(_leap, q) +
                Offset(sin(q * 9 - t * 4) * 26, cos(q * 9) * 14),
            clamp01(d - 0.98),
            d,
            25,
            t,
            facing: 1,
          );
        });
      }
      c.scoped(() {
        c
          ..translate(
            Offset(
              lerp(236, 126, easeInOut(progress(time, 0.24, 0.42))),
              lerp(660, 744, easeOut(k)),
            ),
          )
          ..scale(lerp(1.56, 1.9, easeOut(k)))
          ..rotate(-0.07)
          ..glow(const Offset(10, -90), 170, const Color(0x803CE6A0));
        _art.figure(
          c,
          QuanVuMoves.filmCut.at(time).copyWith(sweep: 0.8),
          t,
          wind: 0.9,
        );
      });
      final shown = progress(time, 0.33, 0.52);
      if (shown > 0) {
        InkEffects.slash(
          c,
          _cut,
          104,
          easeOutStrong(shown),
          1 - progress(time, 0.75, 1.2) * 0.75,
        );
        _sparks(c, time);
      }
      _drawTitle(c, progress(time, 0.46, 1.2));
    });
    InkEffects.embers(c, t, 36, const [InkEffects.jade, InkEffects.gold]);
  }

  void _sparks(InkCanvas c, double time) => c.scoped(() {
    c.isAdditive = true;
    for (var i = 0; i < 34; i++) {
      final u = scatter(i);
      final k = progress(time, 0.36 + u * 0.1, 0.9 + scatter(i + 4) * 0.4);
      if (k <= 0 || k >= 1) continue;
      final ray = Offset.fromDirection(scatter(i + 9) * 2 * pi);
      final from =
          _cut[(u * 46).floor()] +
          ray * (easeOut(k) * (40 + scatter(i + 2) * 120));
      c
        ..alpha = 1 - k
        ..line(
          from,
          from + ray * 16,
          2.4 * (1 - k) + 0.4,
          i % 3 != 0 ? const Color(0xFFA9FFD8) : InkEffects.gold,
        );
    }
  });

  /// Từng chữ của tên chiêu đập xuống.
  void _drawTitle(InkCanvas c, double k) => c.scoped(() {
    c
      ..translate(const Offset(128, 128))
      ..rotate(-0.075)
      ..scale(0.92);
    for (final (i, word) in _title.indexed) {
      final q = progress(k, i * 0.16, i * 0.16 + 0.3);
      if (q <= 0) continue;
      c.scoped(() {
        c
          ..translate(Offset(-8.0 + i * 30, i * 84 - 22))
          ..scale(lerp(2.3, 1, easeOutStrong(q)));
        final fade = min(1.0, q * 3);
        if (fade < 1) {
          c.canvas.saveLayer(
            const Rect.fromLTRB(-200, -90, 200, 70),
            Paint()..color = Color.fromRGBO(0, 0, 0, fade),
          );
        }
        word.paintCentered(c.canvas, const Offset(0, 24));
        if (fade < 1) c.canvas.restore();
      });
    }
  });

  // ---- Hậu kỳ

  /// Lóa sáng: thu cảnh xuống rất nhỏ, nhân với chính nó để giữ phần sáng, rồi
  /// phóng lên cộng vào cảnh. Sau đó tối bốn góc.
  void _finish(Canvas canvas, Picture picture, double bloom, double vignette) {
    const small = Size(98, 211);
    const tiny = Size(33, 71);
    final scene = _toImage(small, (canvas) {
      canvas
        ..scale(small.width / _width, small.height / _height)
        ..drawPicture(picture);
    });
    final bright = _toImage(small, (canvas) {
      canvas
        ..drawImage(scene, Offset.zero, Paint())
        ..drawImage(
          scene,
          Offset.zero,
          Paint()..blendMode = BlendMode.multiply,
        );
    });
    final soft = _toImage(tiny, (canvas) {
      canvas.drawImageRect(
        bright,
        Offset.zero & small,
        Offset.zero & tiny,
        Paint()..filterQuality = FilterQuality.medium,
      );
    });
    void add(Image image, double strength) => canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.screen
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, strength),
    );
    add(bright, bloom * 0.55);
    add(soft, bloom);
    scene.dispose();
    bright.dispose();
    soft.dispose();
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = Gradient.radial(
          const Offset(_width / 2, _height * 0.48),
          _height * 0.68,
          [
            const Color(0x0002080C),
            const Color(0x0002080C),
            const Color(0xFF02080C).withValues(alpha: vignette),
          ],
          const [0, 0.368, 1],
        ),
    );
  }

  static Image _toImage(Size size, void Function(Canvas) draw) {
    final recorder = PictureRecorder();
    draw(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.toInt(), size.height.toInt());
    picture.dispose();
    return image;
  }

  /// Chuyển cảnh bằng một nét mực quét ngang.
  void _wipe(InkCanvas c, double t, double at) {
    final k = progress(t, at - 0.1, at + 0.13);
    if (k <= 0 || k >= 1) return;
    const ink = Color(0xFF020A0A);
    c.scoped(() {
      c
        ..translate(Offset(lerp(-620, _width + 230, k), 422))
        ..rotate(-0.28)
        ..brush(
          const [Offset(-420, 0), Offset.zero, Offset(420, 0)],
          1300 * pow(sin(k * pi), 0.4).toDouble(),
          ink,
          0.7,
          0.7,
        );
      for (var i = 0; i < 16; i++) {
        final y = -560.0 + i * 75;
        c.brush(
          [
            Offset(-560 - scatter(i) * 160, y),
            Offset(0, y),
            Offset(470 + scatter(i + 4) * 200, y),
          ],
          26,
          i % 5 != 0 ? ink : const Color(0xFF39D694),
          0.1,
          0.05,
        );
      }
    });
  }
}
