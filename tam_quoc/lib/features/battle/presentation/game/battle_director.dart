import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../core/audio/game_audio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../core/drawing/ink/ink_math.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/battle_event.dart';
import '../../domain/entities/battle_report.dart';
import '../../domain/entities/skill.dart';
import 'battle_game.dart';
import 'battle_layout.dart';
import 'battle_turn.dart';
import 'battle_unit_view.dart';
import 'ink_effects.dart';
import 'quan_vu/quan_vu_scene.dart';
import 'timed_effect.dart';
import 'ultimate_banner.dart';

/// Diễn lần lượt từng lượt của trận. Mỗi lượt được dựng thành một dãy việc theo
/// giờ ([at], [tween]) rồi chạy theo thời gian của game, nên đổi tốc độ hay tạm
/// dừng không cần xử lý riêng.
class BattleDirector extends Component with HasGameReference<BattleGame> {
  late final List<BattleTurn> _turns;
  int _next = 0;
  double _time = 0;
  double _length = 0.5;

  /// Đòn thường diễn nhanh cho trận gọn; ultimate giữ nhịp để kịp nhìn.
  static const _basicPace = 1.5;

  /// Trận dài chừng này giây ở tốc độ x1, không kể phim ultimate.
  static double secondsOf(BattleReport report) =>
      _plainSeconds(report) / hasteOf(report);

  /// Trận nhiều lượt thì diễn nhanh hơn một chút để không kéo quá 40 giây; quá
  /// 1,25 lần thì khó nhìn nên dừng ở đó.
  static double hasteOf(BattleReport report) =>
      (_plainSeconds(report) / 40).clamp(1, 1.25);

  static double _plainSeconds(BattleReport report) => report.events.fold(
    0.5,
    (sum, event) =>
        event is ActionStarted ? sum + (event.isUltimate ? 1.35 : 0.42) : sum,
  );

  double _pace = 1;
  final _tasks = <_Task>[];
  bool _isFinished = false;

  @override
  void onLoad() => _turns = BattleTurn.split(game.report.events);

  @override
  void update(double dt) {
    if (_isFinished) return;
    _time += dt * _pace;
    // Việc đang chạy có thể kết thúc cả trận (bỏ qua) hoặc thêm việc mới.
    for (final task in List.of(_tasks)) {
      if (task.run(_time)) _tasks.remove(task);
      if (_isFinished) return;
    }
    if (_time < _length) return;
    if (_next == _turns.length) {
      // Tướng gục sau cùng còn đang mờ dần thì chờ xong mới báo kết quả.
      if (_tasks.isEmpty) _finish();
    } else {
      _play(_turns[_next++]);
    }
  }

  void skipToEnd() {
    if (_isFinished) return;
    _tasks.clear();
    for (final effect in [
      ...game.world.children.whereType<TimedEffect>(),
      ...game.camera.viewport.children,
    ]) {
      effect.removeFromParent();
    }
    for (final (index, view) in game.views.indexed) {
      view.settle(game.report.units[index].last);
    }
    game.dim.strength = 0;
    resetCamera();
    game.isFilmPlaying.value = false;
    _finish();
  }

  void _finish() {
    _isFinished = true;
    game.audio.play(
      game.report.isWin ? SoundEffect.victory : SoundEffect.defeat,
    );
    game.onFinished();
  }

  // ---- Công cụ cho các cảnh

  void at(double time, void Function() action) =>
      _tasks.add(_Task(time, time, (_) => action()));

  /// Gọi [apply] mỗi khung hình với phần đã chạy từ 0 tới 1; luôn có lần cuối
  /// đúng bằng 1.
  ///
  /// Có [owner] thì là phần đuôi của riêng tướng đó, như lùi về chỗ hay ngã
  /// xuống: lượt sau cứ bắt đầu, phần này diễn nốt song song.
  void tween(
    double start,
    double duration,
    void Function(double k) apply, {
    BattleUnitView? owner,
  }) => _tasks.add(_Task(start, start + duration, apply, owner));

  /// Đưa mọi chuyển động dở của [view] tới đích trước khi nó diễn việc mới.
  void _settle(BattleUnitView view) {
    for (final task in List.of(_tasks)) {
      if (task.owner == view && task.finish(_time)) _tasks.remove(task);
    }
  }

  /// Tới thẳng giây [time] của lượt, bỏ các việc chưa tới lượt trước đó.
  void jumpTo(double time) {
    if (time <= _time) return;
    _tasks.removeWhere((task) => task.endsBefore(time));
    _time = time;
  }

  void effect(TimedEffect effect) => game.world.add(effect);

  void resetCamera() => game
    ..zoom = 1
    ..focus = BattleLayout.focus;

  // ---- Một lượt

  void _play(BattleTurn turn) {
    final view = game.views[turn.unit];
    // Quan Vũ kéo cả khung hình theo nên mọi thứ khác phải yên trước đã.
    final needsQuiet = view is QuanVuUnitView;
    for (final task in List.of(_tasks)) {
      if (task.owner == null || task.owner == view || needsQuiet) {
        task.finish();
        _tasks.remove(task);
      } else {
        task.shift(-_time);
      }
    }
    _time = 0;
    final action = turn.action;
    if (action != null) view.isStunned = false;
    final hero = view.unit.member.hero;
    game.hud.value = BattleHud(
      round: turn.round,
      unit: turn.unit,
      vitals: view.vitals,
      upcoming: [for (final next in _turns.skip(_next).take(5)) next.unit],
      move: (action?.isUltimate ?? false) ? hero.ultimate.name : null,
    );

    _pace = action?.isUltimate ?? false ? 1 : _basicPace;

    var start = 0.0;
    if (turn.opening.isNotEmpty) {
      apply(turn.opening);
      final isVisible = turn.opening.any((event) => event is! VitalsChanged);
      start = isVisible ? 0.45 : 0;
    }
    if (action == null) {
      _length = start + 0.35;
      return;
    }
    if (view is QuanVuUnitView && action.targets.isNotEmpty) {
      final scene = QuanVuScene(this, view, turn);
      _length = action.isUltimate ? scene.ultimate(start) : scene.slash(start);
    } else {
      _length = action.isUltimate
          ? _ultimate(view, turn, start)
          : _attack(view, turn, start);
    }
  }

  double _attack(BattleUnitView view, BattleTurn turn, double start) {
    final targets = targetsOf(turn);
    final hero = view.unit.member.hero;
    final isMelee =
        hero.basicTarget == TargetRule.nearest &&
        (hero.role == HeroRole.attacker || hero.role == HeroRole.guardian);
    final impact = start + (isMelee ? 0.3 : 0.42);
    at(start, () => apply(turn.cost));
    if (isMelee) {
      final lunge =
          targets.first.home - view.home - Offset(46 * view.direction, 0);
      tween(start, 0.3, (k) {
        view
          ..offset = lunge * easeIn(k)
          ..tilt = -0.16 * k;
      }, owner: view);
      tween(impact + 0.12, 0.3, (k) {
        final back = easeInOut(k);
        view
          ..offset = lunge * (1 - back) - Offset(0, 22 * 4 * back * (1 - back))
          ..tilt = -0.16 * (1 - k);
      }, owner: view);
    } else {
      tween(start, 0.24, (k) => view.tilt = 0.12 * _bump(k), owner: view);
      for (final target in targets) {
        _shoot(view, target, start + 0.14, impact);
      }
    }
    at(impact, () => game.audio.play(SoundEffect.hit));
    for (final (index, hit) in turn.hits.indexed) {
      at(impact, () => strike(hit, targets[index]));
    }
    return impact + 0.25;
  }

  void _shoot(
    BattleUnitView view,
    BattleUnitView target,
    double start,
    double impact,
  ) => at(start, () {
    final from = view.chest + Offset(20 * view.direction, 0);
    final to = target.chest;
    final color = colorOf(view);
    effect(
      TimedEffect(
        duration: impact - start,
        draw: (c, t) {
          final k = t / (impact - start);
          Offset path(double k) =>
              Offset.lerp(from, to, clamp01(k))! -
              Offset(0, 26 * 4 * k * (1 - k));
          c
            ..isAdditive = true
            ..brush(
              [for (var i = 0; i <= 6; i++) path(k - 0.28 + i * 0.28 / 6)],
              9,
              color,
              0,
              0.9,
            )
            ..glow(path(k), 22, color);
        },
      ),
    );
  });

  /// Ultimate chung cho tướng chưa có đoạn diễn riêng.
  double _ultimate(BattleUnitView view, BattleTurn turn, double start) {
    final hero = view.unit.member.hero;
    final targets = targetsOf(turn);
    final color = colorOf(view);
    final impact = start + 0.85;
    at(start, () {
      apply(turn.cost);
      game.audio.play(SoundEffect.cast);
      game.camera.viewport.add(
        UltimateBanner(
          face: game.art.faceOf(hero),
          title: hero.ultimate.name,
          color: AppColors.faction(hero.faction),
          isEnemy: view.isEnemy,
        ),
      );
      effect(
        TimedEffect(
          duration: 0.95,
          priority: EffectLayer.ground,
          draw: (c, t) => _runeCircle(c, view.home, t, 0.95, color),
        ),
      );
    });
    tween(start, 0.25, (k) => game.dim.strength = 0.5 * k);
    tween(start + 0.62, 0.2, (k) {
      view.offset = Offset(18 * view.direction * _bump(k), -12 * _bump(k));
    });
    if (targets.isEmpty) {
      at(impact, () {
        apply(turn.hits.first);
        for (final ally in game.views) {
          if (ally.isEnemy == view.isEnemy && ally.vitals.health > 0) {
            effect(
              TimedEffect(
                duration: 0.7,
                draw: (c, t) {
                  InkEffects.groundRing(c, ally.home, t / 0.7, 40, color);
                  c.glow(ally.chest, 46, color, (1 - t / 0.7) * 0.6);
                },
              ),
            );
          }
        }
      });
    }
    for (final (index, hit) in turn.hits.indexed) {
      if (targets.isEmpty) break;
      final target = targets[index];
      at(impact + index * 0.08, () {
        game
          ..shake(6)
          ..audio.play(SoundEffect.hit);
        strike(hit, target, color: color, size: 1.25);
      });
    }
    final end = impact + (targets.length - 1).clamp(0, 9) * 0.08 + 0.35;
    tween(end - 0.2, 0.2, (k) => game.dim.strength = 0.5 * (1 - k));
    return end;
  }

  void _runeCircle(
    InkCanvas c,
    Offset at,
    double t,
    double duration,
    Color color,
  ) => c.scoped(() {
    final grow = easeOutStrong(progress(t, 0, duration * 0.5));
    c
      ..alpha =
          progress(t, 0, 0.3) * (1 - progress(t, duration - 0.3, duration))
      ..isAdditive = true
      ..translate(at)
      ..scale(lerp(0.3, 0.5, grow), lerp(0.1, 0.17, grow))
      ..rotate(t * 1.6)
      ..layer(game.art.effects['rune']);
    c.glow(Offset.zero, 130, color, c.alpha * 0.8);
  });

  /// Các tướng thực sự bị đánh, khớp từng nhóm trong [BattleTurn.hits].
  List<BattleUnitView> targetsOf(BattleTurn turn) => [
    for (final hit in turn.hits)
      if (hit.firstOrNull case final event?)
        if (event
            case DamageDealt(:final target, source: DamageSource.hit) ||
                AttackDodged(:final target))
          game.views[target],
  ];

  Color colorOf(BattleUnitView view) => switch (view.unit.member.hero.faction) {
    Faction.wei => const Color(0xFF5FB4FF),
    Faction.shu => const Color(0xFF4FE0A4),
    Faction.wu => const Color(0xFFFF7A5C),
    Faction.divine => const Color(0xFFFFD15C),
    Faction.demon => const Color(0xFFB87BFF),
  };

  // ---- Áp sự kiện lên hình

  /// Một cú trúng đòn: chớp nổ, đẩy lùi, rồi áp hệ quả.
  void strike(
    List<BattleEvent> hit,
    BattleUnitView target, {
    Color color = const Color(0xFFFFB347),
    double size = 1,
    double push = 22,
  }) {
    if (hit.firstOrNull is DamageDealt) {
      _settle(target);
      final at = target.chest;
      effect(
        TimedEffect(
          duration: 0.44,
          draw: (c, t) =>
              InkEffects.burst(c, at, t / 0.44, size: size, color: color),
        ),
      );
      target.flashColor = Color.lerp(color, const Color(0xFFFFFFFF), 0.7)!;
      tween(_time, 0.4, (k) {
        if (target.vitals.health <= 0) return;
        final bump = _bump(easeOut(k));
        target
          ..offset = Offset(-target.direction * push * bump, 0)
          ..tilt = 0.3 * bump;
      }, owner: target);
      tween(_time, 0.18, (k) => target.flash = 1 - k, owner: target);
    }
    apply(hit, size: size);
  }

  void apply(List<BattleEvent> events, {double size = 1}) {
    final rows = <int, int>{};
    void text(int unit, String value, _TextKind kind, [double scale = 1]) {
      final row = rows.update(unit, (n) => n + 1, ifAbsent: () => 0);
      _floatText(game.views[unit], value, kind, row, scale);
    }

    for (final event in events) {
      switch (event) {
        case VitalsChanged(:final unit, :final vitals):
          game.views[unit].vitals = vitals;
          if (unit == game.hud.value.unit) {
            game.hud.value = game.hud.value.withVitals(vitals);
          }
        case DamageDealt(
          :final target,
          :final amount,
          :final source,
          :final isCritical,
        ):
          text(
            target,
            '-${formatThousands(amount.round())}',
            source != DamageSource.hit
                ? _TextKind.minor
                : isCritical
                ? _TextKind.critical
                : _TextKind.damage,
            size,
          );
        case AttackDodged(:final target):
          text(target, AppStrings.battleDodge, _TextKind.status);
        case Healed(:final target, :final amount):
          // Hồi máu vặt mỗi lượt thì không cần hiện số.
          if (amount >= 1) {
            text(target, '+${formatThousands(amount.round())}', _TextKind.heal);
          }
        case StatusApplied(:final target, :final status):
          if (status == BattleStatus.stunned) {
            game.views[target].isStunned = true;
          }
          text(target, AppStrings.battleStatus(status.name), _TextKind.status);
        case TurnSkipped(:final unit):
          game.views[unit].isStunned = false;
          text(unit, AppStrings.battleStunned, _TextKind.status);
        case RuleTriggered(:final unit, :final notice):
          text(unit, AppStrings.battleNotice(notice.name), _TextKind.status);
        case UnitRevived(:final unit):
          final view = game.views[unit];
          _settle(view);
          tween(_time, 0.4, (k) => view.presence = k, owner: view);
        case UnitDefeated(:final unit):
          _fall(game.views[unit]);
        case RoundStarted() || TurnStarted() || ActionStarted():
          break;
      }
    }
  }

  void _fall(BattleUnitView view) =>
      tween(_time, 0.6, (k) => view.presence = 1 - easeIn(k), owner: view);

  static const _textStyles = {
    _TextKind.damage: (
      31.0,
      [(9.0, Color(0xFF2A0608)), (4.5, Color(0xFFC4281C))],
      [Color(0xFFFFFBE0), Color(0xFFFFE07A), Color(0xFFFF9A2E)],
    ),
    _TextKind.critical: (
      38.0,
      [(11.0, Color(0xFF2A0608)), (6.0, Color(0xFFE0261C))],
      [Color(0xFFFFFFFF), Color(0xFFFFE36A), Color(0xFFFF6A1E)],
    ),
    _TextKind.minor: (
      21.0,
      [(6.0, Color(0xFF2A0608))],
      [Color(0xFFFFE9D6), Color(0xFFFFB08A), Color(0xFFF0704A)],
    ),
    _TextKind.heal: (
      26.0,
      [(8.0, Color(0xFF06231C)), (4.0, Color(0xFF17855F))],
      [Color(0xFFF2FFE8), Color(0xFFB9FFB0), Color(0xFF5FE07A)],
    ),
    _TextKind.status: (
      20.0,
      [(6.0, Color(0xFF14292A))],
      [Color(0xFFFFFFFF), Color(0xFFFFE9AE), Color(0xFFF2C462)],
    ),
  };

  void _floatText(
    BattleUnitView view,
    String value,
    _TextKind kind,
    int row,
    double scale,
  ) {
    final (fontSize, outlines, gradient) = _textStyles[kind]!;
    final text = InkText(
      value,
      style: AppTextStyles.display(fontSize),
      outlines: outlines,
      gradient: gradient,
    );
    const duration = 1.0;
    final base = scale > 1 ? 1.1 : 1.0;
    // Tướng cùng hàng ngang đứng sát nhau nên số của ba cột bay ở ba độ cao,
    // sát thương phụ nằm thấp nhất, để không đè lên nhau.
    final lift = kind == _TextKind.minor
        ? 34.0
        : const [-18.0, -52.0, 14.0][(view.unit.member.slot - 1) ~/ 3];
    final spot = view.chest + Offset(row.isOdd ? 14 : 0, lift + row * 24);
    // Cột sau sát mép màn: đẩy vào để số không bị cắt.
    final half = text.width * base / 2 + 8;
    final from = Offset(
      spot.dx.clamp(half, BattleLayout.size.width - half),
      spot.dy,
    );
    effect(
      _FloatingText(
        text,
        duration: duration,
        draw: (c, t) {
          final k = t / duration;
          final pop = lerp(2.2, 1, easeOutStrong(progress(k, 0, 0.13)));
          c.scoped(() {
            c
              ..translate(from - Offset(0, 30 * easeOut(k)))
              ..scale(pop * base)
              ..rotate(-0.04);
            final fade = 1 - progress(k, 0.75, 1);
            if (fade < 1) {
              c.canvas.saveLayer(
                const Rect.fromLTRB(-100, -46, 100, 20),
                Paint()..color = Color.fromRGBO(0, 0, 0, fade),
              );
            }
            text.paintCentered(c.canvas, Offset.zero);
            if (fade < 1) c.canvas.restore();
          });
        },
      ),
    );
  }

  /// Lên rồi xuống trong khoảng 0-1.
  static double _bump(double k) => 4 * k * (1 - k);
}

enum _TextKind { damage, critical, minor, heal, status }

class _FloatingText extends TimedEffect {
  _FloatingText(this._text, {required super.duration, required super.draw})
    : super(priority: EffectLayer.text);

  final InkText _text;

  @override
  void onRemove() {
    _text.dispose();
    super.onRemove();
  }
}

class _Task {
  _Task(this._start, this._end, this._apply, [this.owner]);

  double _start;
  double _end;
  final void Function(double) _apply;
  final BattleUnitView? owner;
  bool _isDone = false;

  /// Tới thẳng đích. Có [time] thì bỏ qua việc chưa tới giờ, trả về false.
  bool finish([double? time]) {
    if (time != null && time < _start) return false;
    if (!_isDone) {
      _isDone = true;
      _apply(1);
    }
    return true;
  }

  void shift(double by) {
    _start += by;
    _end += by;
  }

  bool endsBefore(double time) => _end < time;

  /// Trả về true khi đã xong.
  bool run(double time) {
    if (_isDone) return true;
    if (time < _start) return false;
    if (time >= _end) return finish();
    _apply((time - _start) / (_end - _start));
    return false;
  }
}
