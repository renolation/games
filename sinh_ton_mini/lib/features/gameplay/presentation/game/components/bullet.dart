import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../image_bounds.dart';
import '../survival_game.dart';
import 'enemy.dart';

/// Đạn lấy từ pool, nên mọi trạng thái phải được đặt lại trong [fire].
class Bullet extends PositionComponent
    with HasGameReference<SurvivalGame>, CollisionCallbacks {
  Bullet()
    : super(size: Vector2.all(Balance.bulletRadius * 2), anchor: Anchor.center);

  static final _paint = Paint()..filterQuality = FilterQuality.medium;
  static final _imageRect = Rect.fromCenter(
    center: Offset.zero,
    width: Balance.bulletWidth,
    height: Balance.bulletHeight,
  );

  final Vector2 _direction = Vector2.zero();
  double _damage = 0;
  double _distanceLeft = 0;
  bool _isSpent = true;

  /// Góc xoay của ảnh. Hitbox tròn nên không cần xoay theo.
  double imageAngle = 0;

  /// [turn] là góc lệch so với hướng tới [target], cho đạn bắn cùng lúc.
  void fire(
    Vector2 from,
    Vector2 target, {
    required double damage,
    double turn = 0,
  }) {
    _damage = damage;
    position.setFrom(from);
    _direction
      ..setFrom(target)
      ..sub(from);
    // Địch đứng trùng tâm người chơi thì hướng nào cũng trúng.
    if (_direction.isZero()) _direction.setValues(0, -1);
    _direction
      ..normalize()
      ..rotate(turn);
    imageAngle = atan2(_direction.y, _direction.x);
    _distanceLeft = Balance.bulletMaxDistance;
    _isSpent = false;
  }

  @override
  Future<void> onLoad() async {
    await add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isSpent) return;
    final step = Balance.bulletSpeed * dt;
    position.addScaled(_direction, step);
    if (game.skin.bulletSpins) imageAngle += Balance.bulletSpinSpeed * dt;
    _distanceLeft -= step;
    if (_distanceLeft <= 0) _expire();
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (_isSpent || other is! Enemy || !other.isAlive) return;
    _expire();
    game.damageEnemy(other, _damage);
  }

  void _expire() {
    _isSpent = true;
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final image = game.bulletImage;
    canvas
      ..translate(Balance.bulletRadius, Balance.bulletRadius)
      ..rotate(imageAngle)
      ..drawImageRect(image, image.bounds, _imageRect, _paint);
  }
}
