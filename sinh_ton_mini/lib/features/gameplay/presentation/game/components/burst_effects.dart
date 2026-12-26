import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';

import '../../../domain/rig/anim_spec.dart';
import '../survival_game.dart';

/// Vòng sáng lan ra cùng vài hạt bắn tung khi quái chết. Chỉ để nhìn; không
/// tính sát thương hay va chạm.
class DeathPop extends Component {
  DeathPop({
    required Vector2 center,
    required double radius,
    required Color color,
    required Random random,
    int sparks = AnimSpec.deathDust,
    this._duration = AnimSpec.deathDuration,
  }) : _center = center.toOffset(),
       _radius = radius {
    _color = color;
    for (var i = 0; i < sparks; i++) {
      final angle = random.nextDouble() * 2 * pi;
      // Hạt bắn ra nhanh chậm khác nhau cho tự nhiên.
      final speed = radius * (4 + random.nextDouble() * 4);
      _sparks.add(Offset(cos(angle) * speed, sin(angle) * speed));
    }
  }

  final Offset _center;
  final double _radius;
  final double _duration;
  late final Color _color;
  final List<Offset> _sparks = [];
  final _paint = Paint();
  final _ringPaint = Paint()..style = PaintingStyle.stroke;

  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= _duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final t = _age / _duration; // 0..1
    final fade = 1 - t;

    _ringPaint
      ..color = _color.withValues(alpha: fade * 0.5)
      ..strokeWidth = 1 + 3 * fade;
    canvas.drawCircle(_center, _radius * (0.6 + t * 1.4), _ringPaint);

    _paint.color = _color.withValues(alpha: fade);
    final size = 1 + 3 * fade;
    for (final velocity in _sparks) {
      canvas.drawCircle(_center + velocity * _age, size, _paint);
    }
  }
}

/// Chữ nổi lên và mờ dần: "+ngọc" khi nhặt, số sát thương khi trúng quái. Lấy
/// từ pool nên mọi trạng thái được đặt lại trong [show]. Chỉ để nhìn.
class FloatingText extends PositionComponent
    with HasGameReference<SurvivalGame> {
  FloatingText();

  String _text = '';
  TextPaint _painter = TextPaint(style: const TextStyle());
  double _rise = 0;
  double _life = 1;
  double _age = 0;
  final _fadePaint = Paint();

  void show(
    String text, {
    required Vector2 at,
    required Color color,
    required double fontSize,
    double rise = AnimSpec.floatRise,
    double life = AnimSpec.floatLife,
  }) {
    _text = text;
    // Dựng lại TextPaint một lần mỗi lần hiện, không phải mỗi frame.
    _painter = TextPaint(
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
      ),
    );
    _rise = rise;
    _life = life;
    _age = 0;
    position.setFrom(at);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Component dùng lại có thể bị bỏ khỏi danh sách trước khi gắn vào sân.
    if (!game.floatTexts.contains(this)) return removeFromParent();
    _age += dt;
    position.y -= _rise * dt / _life;
    if (_age >= _life) {
      game.floatTexts.remove(this);
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_age / _life).clamp(0.0, 1.0);
    final fade = (1 - t).clamp(0.0, 1.0);
    final scale = _popScale(t);
    // Một lớp để mờ cả chữ mà không dựng lại TextPaint mỗi frame.
    _fadePaint.color = Color.fromARGB((255 * fade).round(), 255, 255, 255);
    canvas
      ..saveLayer(null, _fadePaint)
      ..scale(scale);
    _painter.render(canvas, _text, Vector2.zero(), anchor: Anchor.center);
    canvas.restore();
  }

  /// Phóng 0,4 → 1,3 → 1 ở hai mốc đầu đời chữ, rồi giữ nguyên.
  static double _popScale(double t) {
    if (t < AnimSpec.floatPopIn) {
      return lerpDouble(
        AnimSpec.floatScaleStart,
        AnimSpec.floatScalePeak,
        t / AnimSpec.floatPopIn,
      )!;
    }
    if (t < AnimSpec.floatPopSettle) {
      return lerpDouble(
        AnimSpec.floatScalePeak,
        1.0,
        (t - AnimSpec.floatPopIn) /
            (AnimSpec.floatPopSettle - AnimSpec.floatPopIn),
      )!;
    }
    return 1;
  }
}
