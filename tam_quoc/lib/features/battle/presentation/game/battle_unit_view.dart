import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextStyle;

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/ink/ink_canvas.dart';
import '../../../../core/drawing/ink/ink_math.dart';
import '../../domain/entities/battle_event.dart';
import '../../domain/entities/battle_report.dart';
import 'battle_layout.dart';
import 'quan_vu/quan_vu_art.dart';
import 'quan_vu/quan_vu_pose.dart';
import 'timed_effect.dart';

/// Một tướng đứng trong trận, cùng khung máu và nộ trên đầu. Lớp con vẽ thân.
abstract class BattleUnitView extends Component {
  BattleUnitView(this.unit)
    : vitals = unit.initial,
      _shownHealth = unit.initial.healthRatio,
      _shownRage = unit.initial.rage / 100,
      home = BattleLayout.home(unit.member.slot, isEnemy: unit.isEnemy) {
    priority = EffectLayer.units + home.dy.round();
  }

  final BattleUnit unit;
  final Offset home;
  Vitals vitals;

  /// Lệch khỏi chỗ đứng, khi lao tới hoặc bị đẩy lùi.
  Offset offset = Offset.zero;

  /// Góc ngả người, dương là ngả ra sau.
  double tilt = 0;

  /// Mức chớp sáng khi trúng đòn, từ 0 tới 1.
  double flash = 0;
  Color flashColor = const Color(0xFFFFF6DC);

  /// 1 khi còn sống, 0 khi đã ngã hẳn.
  double presence = 1;
  bool isTagVisible = true;

  /// Máy quay đang sát mặt thì khung máu to quá, che cả thanh chữ trên.
  bool isCloseUp = false;
  bool isStunned = false;

  double _time = 0;
  double _shownHealth;
  double _shownRage;

  bool get isEnemy => unit.isEnemy;
  double get direction => isEnemy ? -1 : 1;
  Offset get position => home + offset;

  /// Ngang ngực, nơi đòn đánh và chữ sát thương hiện ra.
  Offset get chest => home - const Offset(0, 46);

  double get tagHeight => 114;

  double get time => _time;

  void paintBody(InkCanvas c);

  /// Nhảy thẳng tới trạng thái cuối, dùng khi bỏ qua trận.
  void settle(Vitals last) {
    vitals = last;
    _shownHealth = last.healthRatio;
    _shownRage = last.rage / 100;
    offset = Offset.zero;
    tilt = 0;
    flash = 0;
    isTagVisible = true;
    presence = last.health > 0 ? 1 : 0;
  }

  @override
  void update(double dt) {
    _time += dt;
    final step = min(1.0, dt * 9);
    _shownHealth = lerp(_shownHealth, vitals.healthRatio, step);
    _shownRage = lerp(_shownRage, vitals.rage / 100, step);
  }

  @override
  void render(Canvas canvas) {
    if (presence <= 0) return;
    final c = InkCanvas(canvas);
    _shadow(c);
    c.scoped(() {
      c.translate(position);
      paintBody(c);
    });
    if (isStunned && vitals.health > 0) _stars(c);
    if (isTagVisible && !isCloseUp && vitals.health > 0) _tag(c);
  }

  void _shadow(InkCanvas c) => c.scoped(() {
    const ink = Color(0xFF0E0A0E);
    final strength = 0.55 * presence;
    c
      ..translate(Offset(position.dx - 5, home.dy))
      ..scale(1, 0.32)
      ..discShader(
        Offset.zero,
        30,
        Gradient.radial(
          Offset.zero,
          30,
          [
            ink.withValues(alpha: strength),
            ink.withValues(alpha: strength * 0.75),
            ink.withValues(alpha: 0),
          ],
          const [0, 0.5, 1],
        ),
      );
  });

  void _stars(InkCanvas c) {
    for (var i = 0; i < 3; i++) {
      final angle = _time * 4 + i * 2 * pi / 3;
      c.oval(
        position + Offset(cos(angle) * 18, -98 + sin(angle) * 5),
        3,
        3,
        const Color(0xFFFFE08A),
      );
    }
  }

  // ---- Khung máu

  static const _label = TextStyle(
    fontFamily: AppTextStyles.bodyFamily,
    fontWeight: FontWeight.w400,
    fontSize: 13,
    height: 1.2,
    color: AppColors.textOnDark,
  );

  late final _faction = InkText(
    AppStrings.faction(unit.member.hero.faction),
    style: _label,
  );
  late final _level = InkText('${unit.member.level}', style: _label);

  static const _plate = Color(0xE6080E10);
  static const _rim = Color(0xBFF0C564);

  void _tag(InkCanvas c) {
    final at = Offset(position.dx, position.dy - tagHeight);
    final labelWidth = _faction.width + 8;
    final top = Rect.fromLTWH(
      at.dx - 29,
      at.dy - 18,
      labelWidth + _level.width + 9,
      16,
    );
    final frame = Rect.fromLTWH(at.dx - 30, at.dy - 1, 60, 13);
    final outline = Path()
      ..addRect(top)
      ..addRect(frame);
    c
      ..rect(top, _plate)
      ..rect(frame, _plate)
      ..rect(
        Rect.fromLTWH(top.left + 0.5, top.top + 0.5, labelWidth, 15),
        AppColors.faction(unit.member.hero.faction),
      )
      ..stroke(outline, 1, _rim);
    _faction.paintLeft(c.canvas, top.bottomLeft + const Offset(4.5, -3.5));
    _level.paintLeft(c.canvas, top.bottomLeft + Offset(labelWidth + 4.5, -3.5));

    void bar(double y, double height, double ratio, List<Color> colors) {
      final fill = Rect.fromLTWH(at.dx - 28, y, 56 * clamp01(ratio), height);
      if (fill.width <= 0) return;
      c.rectShader(fill, linearShader(fill.topLeft, fill.bottomLeft, colors));
    }

    bar(
      at.dy + 0.8,
      6,
      _shownHealth,
      isEnemy
          ? const [Color(0xFFFF9A80), Color(0xFFD8402C), Color(0xFF8E1C18)]
          : const [Color(0xFFC9FFB0), Color(0xFF5FC866), Color(0xFF2A7D3E)],
    );
    if (vitals.shield > 0) {
      c.rect(
        Rect.fromLTWH(
          at.dx - 28,
          at.dy + 0.8,
          56 * clamp01(vitals.shield / vitals.maxHealth),
          2,
        ),
        const Color(0xE6D8F1FF),
      );
    }
    bar(
      at.dy + 8,
      2.8,
      _shownRage,
      _shownRage > 0.99
          ? const [Color(0xFFFFF0A0), Color(0xFFFF8A2E)]
          : const [Color(0xFFFFD98A), Color(0xFFE0902A)],
    );
  }

  @override
  void onRemove() {
    _faction.dispose();
    _level.dispose();
    super.onRemove();
  }
}

/// Tướng dùng một hình đứng, cử động bằng cách thở, ngả và lao.
class SpriteUnitView extends BattleUnitView {
  SpriteUnitView(super.unit, this._image);

  final Image _image;

  double get _height => unit.isBoss ? 128 : 97;

  @override
  double get tagHeight => unit.isBoss ? 145 : 114;

  @override
  void paintBody(InkCanvas c) {
    final breath = sin(time * 2.5 + unit.member.slot);
    final width = _height * _image.width / _image.height;
    final target = Rect.fromLTWH(-width / 2, -_height, width, _height);
    final fall = 1 - presence;
    // Mọi hình đều vẽ quay mặt sang phải.
    c
      ..translate(Offset(fall * 20 * -direction, fall * 3))
      ..rotate((tilt + fall * 1.42) * -direction)
      ..scale(direction * (1 - breath * 0.012), 1 + breath * 0.014)
      ..alpha = 1 - progress(fall, 0.65, 1)
      ..image(_image, target);
    if (flash <= 0) return;
    c.canvas.drawImageRect(
      _image,
      Offset.zero & Size(_image.width.toDouble(), _image.height.toDouble()),
      target,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(
          flashColor.withValues(alpha: clamp01(flash) * c.alpha),
          BlendMode.srcIn,
        ),
    );
  }
}

/// Quan Vũ cử động từng khớp.
class QuanVuUnitView extends BattleUnitView {
  QuanVuUnitView(super.unit, this._art);

  final QuanVuArt _art;

  /// Tư thế đang diễn; `null` là đứng thở.
  QuanVuPose? pose;
  double wind = 0;

  @override
  double get tagHeight => 134;

  @override
  void settle(Vitals last) {
    super.settle(last);
    pose = null;
    wind = 0;
  }

  @override
  void paintBody(InkCanvas c) {
    final fall = 1 - presence;
    final current = pose ?? QuanVuMoves.idle(time);
    void draw() {
      c
        ..rotate((tilt + fall * 1.42) * -direction)
        ..scale(QuanVuMoves.scale * direction, QuanVuMoves.scale);
      _art.figure(c, current, time, wind: wind);
    }

    final fade = 1 - progress(fall, 0.65, 1);
    if (fade < 1) {
      c.canvas.saveLayer(
        const Rect.fromLTRB(-160, -190, 160, 40),
        Paint()..color = Color.fromRGBO(0, 0, 0, fade),
      );
      draw();
      c.canvas.restore();
      return;
    }
    draw();
    if (flash > 0) {
      c.glow(
        const Offset(0, -60),
        70,
        flashColor.withValues(alpha: 0.7),
        flash,
      );
    }
  }
}
