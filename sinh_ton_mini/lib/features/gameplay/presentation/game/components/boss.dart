import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/drawing/svg_path.dart';
import '../../../domain/balance.dart';
import '../../../domain/boss_pattern.dart';
import '../../../domain/entities/enemy_type.dart';
import 'enemy.dart';
import 'slam_warning.dart';

/// Vua Slime. Vũ khí của người chơi coi trùm như một con quái, nhưng trùm
/// không bị đẩy lùi hay làm chậm, và ra đòn theo [BossPattern].
class Boss extends Enemy {
  /// Ảnh Slime có chỏm ở trên, nên tâm thân nằm thấp hơn tâm ảnh.
  static const _bodyOffset = 18.0;
  static const _hopHeight = 90.0;

  /// Trùm chỉ rời đất ở phần cuối của thời gian báo trước.
  static const _leapFrom = 0.55;

  static final _crown = parseSvgPath(
    'M-34 -84L-40 -122L-18 -104L0 -130L18 -104L40 -122L34 -84Z',
  );
  static const _gemCenter = Offset(0, -98);
  static final _crownPaint = Paint()..color = const Color(0xFFFFD60A);
  static final _gemPaint = Paint()..color = const Color(0xFFEF4444);
  static final _linePaint = Paint()
    ..color = const Color(0xFF0B0D1A)
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 4;

  /// Ảnh Slime rộng 200 đơn vị trong bản vẽ có vương miện.
  static const _drawingWidth = 200.0;

  final _pattern = BossPattern();
  final _shotTarget = Vector2.zero();
  final _leapStart = Vector2.zero();
  final _leapEnd = Vector2.zero();
  SlamWarning? _warning;
  double _lift = 0;

  void appear(Vector2 at, {required double hp}) {
    prepare(
      EnemyType.slime,
      at.toOffset(),
      stats: Balance.boss,
      hp: hp,
      touchDamage: Balance.boss.damage.toDouble(),
    );
    _pattern.reset();
    _lift = 0;
  }

  /// Đang bay thì không chạm vào ai.
  @override
  bool get canTouch => isAlive && _lift == 0;

  @override
  void knockBack(Vector2 from) {}

  @override
  void act(double dt) {
    final actions = _pattern.update(dt);
    if (actions.shoots) _shootAround();
    if (actions.slams) _slam();
    if (actions.aims) _aim();
    final progress = _pattern.aimProgress;
    if (progress == null) {
      walkToPlayer(stats.speed * dt);
    } else {
      _leap(max(0, (progress - _leapFrom) / (1 - _leapFrom)));
    }
  }

  void _shootAround() {
    const count = Balance.bossShotCount;
    for (var i = 0; i < count; i++) {
      final angle = 2 * pi * i / count;
      _shotTarget
        ..setValues(cos(angle), sin(angle))
        ..add(position);
      game.bossFire.shoot(
        EnemyType.slime,
        stats.attack,
        damage: stats.attack.damage.toDouble(),
        from: position,
        target: _shotTarget,
      );
    }
  }

  void _aim() {
    _leapStart.setFrom(position);
    _leapEnd.setFrom(game.player.position);
    final warning = _warning = SlamWarning(_leapEnd.toOffset());
    game.world.add(warning);
  }

  void _leap(double part) {
    position
      ..setFrom(_leapEnd)
      ..sub(_leapStart)
      ..scale(part)
      ..add(_leapStart);
    _lift = sin(part * pi) * _hopHeight;
  }

  void _slam() {
    position.setFrom(_leapEnd);
    _lift = 0;
    clearWarning();
    game.slamPlayer(_leapEnd);
  }

  /// Trùm đang nhảy thì vị trí bám theo đường bay, nên phải bỏ cú nhảy trước
  /// khi dời trùm đi chỗ khác.
  void cancelLeap() {
    _pattern.cancelJump();
    _lift = 0;
    clearWarning();
  }

  void clearWarning() {
    _warning?.removeFromParent();
    _warning = null;
  }

  @override
  void onRemove() {
    clearWarning();
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    canvas.translate(0, -_bodyOffset - _lift);
    super.render(canvas);
    // Enemy.render đã dời gốc tọa độ về tâm ảnh.
    canvas
      ..scale(stats.imageWidth / _drawingWidth)
      ..drawPath(_crown, _crownPaint)
      ..drawPath(_crown, _linePaint)
      ..drawCircle(_gemCenter, 6, _gemPaint)
      ..drawCircle(_gemCenter, 6, _linePaint);
  }
}
