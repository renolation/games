import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/boss_pattern.dart';
import '../../../domain/entities/enemy_type.dart';
import 'enemy.dart';
import 'slam_warning.dart';

/// Trùm của bản đồ. Vũ khí của người chơi coi trùm như một con quái, nhưng trùm
/// không bị đẩy lùi hay làm chậm, và ra đòn theo [BossPattern]. Mỗi bản đồ có
/// ảnh trùm riêng (đã vẽ sẵn vương miện).
class Boss extends Enemy {
  static const _hopHeight = 90.0;

  /// Trùm chỉ rời đất ở phần cuối của thời gian báo trước.
  static const _leapFrom = 0.55;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  final _pattern = BossPattern();
  final _shotTarget = Vector2.zero();
  final _leapStart = Vector2.zero();
  final _leapEnd = Vector2.zero();
  SlamWarning? _warning;
  double _lift = 0;
  int _mapIndex = 0;

  void appear(Vector2 at, {required double hp, required int mapIndex}) {
    _mapIndex = mapIndex;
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
    final image = game.bossImages[_mapIndex];
    final w = stats.imageWidth;
    final h = w * Balance.bossImageAspect;
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Rect.fromCenter(center: Offset(0, -_lift), width: w, height: h);
    canvas
      ..translate(width / 2, height / 2)
      ..drawImageRect(image, src, dst, _paint);
  }
}
