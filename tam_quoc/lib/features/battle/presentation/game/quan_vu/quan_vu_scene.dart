import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../../../../../core/audio/game_audio.dart';
import '../../../../../core/drawing/ink/ink_math.dart';
import '../battle_director.dart';
import '../battle_game.dart';
import '../battle_layout.dart';
import '../battle_turn.dart';
import '../battle_unit_view.dart';
import '../ink_effects.dart';
import '../timed_effect.dart';
import 'quan_vu_film.dart';
import 'quan_vu_pose.dart';

/// Hai đòn của Quan Vũ trong trận: chém thường và Thanh Long Trảm.
class QuanVuScene {
  QuanVuScene(this._director, this._view, this._turn);

  final BattleDirector _director;
  final QuanVuUnitView _view;
  final BattleTurn _turn;

  BattleGame get _game => _director.game;
  late final _targets = _director.targetsOf(_turn);

  /// Điểm giữa các mục tiêu.
  late final _middle =
      _targets.fold(Offset.zero, (sum, view) => sum + view.home) /
      _targets.length.toDouble();

  static const _jade = Color(0xFF4FE0A4);

  /// Di chuyển từ chỗ đứng tới sát mục tiêu. Trong chuỗi tư thế, quãng lao là
  /// [full]; ở đây kéo giãn cho vừa khoảng cách thật.
  Offset _offsetOf(QuanVuPose pose, double full, double gap) {
    final reach = _middle - Offset(gap * _view.direction, 0) - _view.home;
    return reach * (pose.x / full) + Offset(0, pose.y);
  }

  double slash(double start) {
    const full = QuanVuMoves.reach;
    const impact = QuanVuMoves.slashImpact;
    final track = QuanVuMoves.slash;
    Offset offset(QuanVuPose pose) => _offsetOf(pose, full, 48);

    _director
      ..at(start, () {
        _director.apply(_turn.cost);
        _game.audio.play(SoundEffect.quanVuSlash);
      })
      ..tween(start, track.duration, (k) {
        final time = k * track.duration;
        final pose = track.at(time);
        _view
          ..pose = k < 1 ? pose : null
          ..offset = k < 1 ? offset(pose) : Offset.zero;
        final near =
            easeInOut(progress(time, 0.04, 0.42)) -
            easeInOut(progress(time, 0.95, 1.45));
        _game
          ..zoom = 1 + 0.2 * near
          ..focus = Offset.lerp(BattleLayout.focus, _middle, near * 0.6)!;
      })
      ..at(start + 0.42, () {
        _director.effect(
          _trail(track, 0.42, 0.36, offset, const [
            (70, 172, Color(0xFFFF9A3C), 0.35),
            (110, 176, Color(0xFFFFE0A0), 0.55),
            (154, 178, Color(0xFFFFFFFF), 0.55),
          ]),
        );
      })
      ..at(start + 0.3, () => _dust(_view.home, 0.55, 0.8, -1))
      ..at(start + impact, () {
        _game.shake(7);
        for (final (index, hit) in _turn.hits.indexed) {
          _director.strike(hit, _targets[index]);
        }
        final middle = _middle;
        _director.effect(
          TimedEffect(
            duration: 0.4,
            draw: (c, t) => InkEffects.groundRing(
              c,
              middle,
              t / 0.4,
              62,
              const Color(0xFFFFD98A),
            ),
          ),
        );
      });
    return start + track.duration + 0.1;
  }

  double ultimate(double start) {
    // Đoạn diễn kín màn hình trước, rồi mới tới phần đánh trong trận.
    final playsFilm = _game.playsFilm;
    final filmLength = playsFilm ? QuanVuFilm.duration : 0.0;
    final cutAt = start + filmLength + QuanVuMoves.ultimateCut;
    final fight = start + filmLength;
    const full = 74.0;
    final track = QuanVuMoves.ultimate;
    Offset offset(QuanVuPose pose) => _offsetOf(pose, full, 48);

    _director
      ..at(start, () => _director.apply(_turn.cost))
      ..at(start, () {
        if (!playsFilm) return;
        _game.isFilmPlaying.value = true;
        _game.camera.viewport.add(
          _FilmLayer(
            QuanVuFilm(_game.art.quanVu!),
            onSkip: () => _director.jumpTo(fight),
          ),
        );
        _game.audio.play(SoundEffect.quanVuFilm);
      })
      ..at(fight, () {
        _game.isFilmPlaying.value = false;
        _game.camera.viewport.children.whereType<_FilmLayer>().forEach(
          (film) => film.removeFromParent(),
        );
        _game.audio
          ..stop(SoundEffect.quanVuFilm)
          ..play(SoundEffect.quanVuUltimate);
        _view.isTagVisible = false;
        _director.effect(_aura());
        _director.effect(_flash());
      })
      ..tween(fight, track.duration, (k) {
        final time = k * track.duration;
        final pose = track.at(time);
        _view
          ..pose = k < 1 ? pose : null
          ..wind = 0.6 * (progress(time, 0, 0.3) - progress(time, 2, 2.6))
          ..offset = k < 1 ? offset(pose) : Offset.zero;
        final close = easeInOut(progress(time, 0, 0.45));
        final cut = easeInOut(progress(time, 0.72, 1.02));
        final leave = easeInOut(progress(time, 2.05, 2.7));
        _game
          ..zoom = 1 + 0.72 * close - 0.46 * cut - 0.26 * leave
          ..focus = Offset.lerp(
            _view.home + Offset(18 * _view.direction, -36),
            BattleLayout.focus,
            cut,
          )!
          ..dim.strength =
              0.62 * (close - easeInOut(progress(time, 1.95, 2.5)));
        _view.isTagVisible = time > 2.5;
      })
      ..at(fight + 0.9, () {
        _director.effect(
          _trail(track, 0.9, 0.4, offset, const [
            (40, 186, Color(0xFF0F8A5C), 0.55),
            (90, 190, Color(0xFF4FE0A4), 0.6),
            (146, 192, Color(0xFFEAFFF4), 0.9),
          ]),
        );
      })
      ..at(cutAt, _cut);
    for (final (index, hit) in _turn.hits.indexed) {
      _director.at(fight + 1.22 + index * 0.16, () {
        final target = _targets[index];
        _game.shake(8);
        _director.strike(hit, target, color: _jade, size: 1.3, push: 30);
        _dust(target.home, 0.7, 0.9, 0);
        _director.effect(
          TimedEffect(
            duration: 0.75,
            draw: (c, t) =>
                InkEffects.rocks(c, target.home, t / 0.75, size: 0.7),
          ),
        );
      });
    }
    return fight + max(track.duration, 1.22 + _turn.hits.length * 0.16) + 0.2;
  }

  /// Lưỡi đao chạm đất: loé sáng, vết chém, đất nứt và rồng lao dọc hàng địch.
  void _cut() {
    _game.shake(13);
    final shift = _middle - const Offset(250, 522);
    final side = _view.direction;
    Offset place(double x, double y) =>
        Offset(_middle.dx + (x - 250) * side, y + shift.dy);
    final ground = place(200, 522);
    final curve = bezier(
      place(206, 330),
      place(330, 420),
      place(330, 600),
      place(196, 716),
      30,
    );
    final smoke = _game.art.effects['smoke'];
    final quanVu = _game.art.quanVu!;
    _director
      ..effect(
        TimedEffect(
          duration: 2.3,
          priority: EffectLayer.ground,
          draw: (c, t) => InkEffects.crack(
            c,
            place(250, 412),
            place(250, 648),
            shown: easeOut(progress(t, 0.06, 0.68)),
            heat: 1 - progress(t, 0.78, 1.68),
            strength: 1 - progress(t, 1.7, 2.3),
          ),
        ),
      )
      ..effect(
        TimedEffect(
          duration: 0.83,
          draw: (c, t) {
            InkEffects.dust(c, smoke, ground, t / 0.73, size: 1.7, drift: 0.3);
            InkEffects.groundRing(
              c,
              ground,
              t / 0.53,
              190,
              const Color(0xFF7DFFC8),
            );
            InkEffects.groundRing(
              c,
              ground,
              progress(t, 0.08, 0.73),
              130,
              const Color(0xFFFFF0B4),
            );
            InkEffects.rocks(c, ground, t / 0.83);
            final k = t / 0.48;
            if (k < 1) {
              InkEffects.slash(
                c,
                curve,
                62 * (1 - k * 0.5),
                easeOutStrong(min(1, k * 3)),
                pow(1 - k, 1.2).toDouble(),
              );
            }
          },
        ),
      )
      ..effect(
        TimedEffect(
          delay: 0.04,
          duration: 0.99,
          draw: (c, t) {
            final d = t / 0.99;
            Offset path(double q) => place(
              252 + sin(q * 8.5 + 0.5) * 40 * (1 - q * 0.3),
              250 + q * 640,
            );
            final head = lerp(-0.02, 1.5, pow(d, 0.9).toDouble());
            c
              ..alpha = d > 0.84 ? (1 - d) / 0.16 : 1
              ..glow(path(head), 150, const Color(0x993CFFAA), c.alpha);
            quanVu.dragon(
              c,
              path,
              (head - 0.78).clamp(0, 1.3),
              head.clamp(0, 1.4),
              16.5,
              t,
              facing: side,
            );
          },
        ),
      )
      ..effect(
        TimedEffect(
          duration: 0.2,
          priority: EffectLayer.text + 1,
          draw: (c, t) => c.rect(
            const Rect.fromLTRB(-400, -600, 800, 1500),
            const Color(0xFFD9FFE9)
                .withValues(alpha: 0.55 * (1 - progress(t, 0.02, 0.2))),
          ),
        ),
      );
  }

  /// Trận đồ và khí xanh bốc lên lúc tụ lực.
  TimedEffect _aura() => TimedEffect(
    duration: 1.1,
    priority: EffectLayer.ground,
    draw: (c, t) {
      final at = _view.home;
      final grow = easeOutStrong(progress(t, 0, 0.5));
      c.scoped(() {
        c
          ..alpha =
              easeInOut(progress(t, 0, 0.35)) *
              (1 - easeInOut(progress(t, 0.8, 1.05)))
          ..isAdditive = true
          ..translate(at + const Offset(6, 0))
          ..scale(lerp(0.3, 0.62, grow), lerp(0.1, 0.2, grow))
          ..rotate(t * 1.6)
          ..layer(_game.art.effects['rune']);
      });
      final k = progress(t, 0, 0.3) * (1 - progress(t, 0.92, 1.05));
      c
        ..glow(
          _view.position - const Offset(0, 50),
          130,
          const Color(0x8C28E696),
          k,
        )
        ..scoped(() {
          c
            ..translate(at)
            ..isAdditive = true;
          const colors = [
            Color(0xFF1FAE7C),
            InkEffects.jade,
            Color(0xFFFFE9A0),
          ];
          for (var i = 0; i < 22; i++) {
            final q = (t * 1.5 + scatter(i)) % 1;
            final x = (scatter(i + 20) * 2 - 1) * 46 * (1 - q * 0.35);
            final y = -q * 160;
            c
              ..alpha = k * sin(q * pi) * 0.75
              ..brush(
                [
                  Offset(x, y + 16),
                  Offset(x + sin(q * 7 + i) * 6, y - 16),
                  Offset(x, y - 52),
                ],
                3 + scatter(i) * 5,
                colors[i % 3],
              );
          }
        });
    },
  );

  /// Từ đoạn diễn chuyển về trận bằng một lớp sáng tan dần.
  TimedEffect _flash() => TimedEffect(
    duration: 0.3,
    priority: EffectLayer.text + 1,
    draw: (c, t) => c.rect(
      const Rect.fromLTRB(-400, -600, 800, 1500),
      const Color(0xFFD9FFE9).withValues(alpha: 1 - t / 0.3),
    ),
  );

  void _dust(Offset at, double duration, double size, double drift) {
    final smoke = _game.art.effects['smoke'];
    _director.effect(
      TimedEffect(
        duration: duration,
        draw: (c, t) => InkEffects.dust(
          c,
          smoke,
          at,
          t / duration,
          size: size,
          drift: drift * _view.direction,
        ),
      ),
    );
  }

  /// Vệt sáng mũi đao quét qua, dựng lại từ các tư thế vừa đi qua.
  TimedEffect _trail(
    PoseTrack track,
    double from,
    double duration,
    Offset Function(QuanVuPose) offset,
    List<(double, double, Color, double)> bands,
  ) => TimedEffect(
    duration: duration,
    draw: (c, t) {
      const scale = QuanVuMoves.scale;
      final side = _view.direction;
      final poses = [
        for (var i = 0; i <= 22; i++)
          if (from + t - i * 0.007 case final time when time >= 0)
            track.at(time),
      ];
      final grips = [
        for (final pose in poses)
          _view.home +
              offset(pose) +
              Offset(pose.grip.dx * scale * side, pose.grip.dy * scale),
      ];
      Offset tip(int i, double radius) =>
          grips[i] +
          Offset(cos(poses[i].blade) * side, sin(poses[i].blade)) *
              (radius * scale);
      c.isAdditive = true;
      for (final (inner, outer, color, strength) in bands) {
        double root(int i) => lerp(inner, outer, i / poses.length * 0.8);
        for (var i = 1; i < poses.length; i++) {
          final near = tip(i - 1, outer);
          final far = tip(i, outer);
          final farRoot = tip(i, root(i));
          final nearRoot = tip(i - 1, root(i - 1));
          c
            ..alpha = strength * pow(1 - i / poses.length, 1.3)
            ..fill(
              Path()
                ..moveTo(near.dx, near.dy)
                ..lineTo(far.dx, far.dy)
                ..lineTo(farRoot.dx, farRoot.dy)
                ..lineTo(nearRoot.dx, nearRoot.dy)
                ..close(),
              color,
            );
        }
      }
    },
  );
}

/// Đoạn diễn phủ kín khung nhìn; chạm để bỏ qua.
class _FilmLayer extends PositionComponent
    with TapCallbacks, HasGameReference<BattleGame> {
  _FilmLayer(this._film, {required this.onSkip}) : super(priority: 10);

  final QuanVuFilm _film;
  final void Function() onSkip;
  double _time = 0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void update(double dt) => _time = min(_time + dt, QuanVuFilm.duration);

  @override
  void render(Canvas canvas) {
    const film = QuanVuFilm.size;
    // Máy dài hơn khung thiết kế thì phóng cho kín, máy ngắn hơn thì cắt bớt
    // trên dưới.
    final scale = max(size.x / film.width, size.y / film.height);
    canvas
      ..save()
      ..clipRect(size.toRect())
      ..translate(
        (size.x - film.width * scale) / 2,
        (size.y - film.height * scale) / 2,
      )
      ..scale(scale);
    _film.render(canvas, _time);
    canvas.restore();
  }

  @override
  void onTapUp(TapUpEvent event) => onSkip();

  @override
  void onRemove() {
    _film.dispose();
    super.onRemove();
  }
}
