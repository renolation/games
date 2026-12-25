import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../image_bounds.dart';
import '../survival_game.dart';
import 'enemy.dart';
import 'enemy_projectile.dart';

class Player extends PositionComponent
    with HasGameReference<SurvivalGame>, CollisionCallbacks {
  Player()
    : super(
        size: Vector2.all(Balance.playerRadius * 2),
        anchor: Anchor.center,
      ) {
    reset();
  }

  static const _blinksPerSecond = 10;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Ảnh lớn hơn hitbox nhưng chung tâm.
  static final _imageRect = Rect.fromCenter(
    center: const Offset(Balance.playerRadius, Balance.playerRadius),
    width: Balance.characterWidth,
    height: Balance.characterHeight,
  );

  /// Hướng đi, độ dài từ 0 (đứng yên) đến 1 (hết tốc độ).
  final Vector2 direction = Vector2.zero();
  double speed = Balance.playerSpeed;
  double _invulnerableFor = 0;
  double _slowFor = 0;
  double _slowFactor = 1;

  bool get isInvulnerable => _invulnerableFor > 0;

  void reset() {
    direction.setZero();
    position.setAll(Balance.arenaSize / 2);
    _invulnerableFor = 0;
    _slowFor = 0;
    _slowFactor = 1;
  }

  void makeInvulnerable(double seconds) =>
      _invulnerableFor = max(_invulnerableFor, seconds);

  /// Nọc Sứa Độc: chỉ còn [factor] tốc độ trong [seconds] giây.
  void applySlow(double factor, double seconds) {
    _slowFactor = factor;
    _slowFor = max(_slowFor, seconds);
  }

  @override
  Future<void> onLoad() async {
    await add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _invulnerableFor = max(0, _invulnerableFor - dt);
    _slowFor = max(0, _slowFor - dt);

    const nearest = Balance.playerRadius;
    const furthest = Balance.arenaSize - Balance.playerRadius;
    final step = speed * (_slowFor > 0 ? _slowFactor : 1) * dt;
    position.setValues(
      (position.x + direction.x * step).clamp(nearest, furthest),
      (position.y + direction.y * step).clamp(nearest, furthest),
    );
  }

  /// Flame gọi hàm này ở mọi frame còn chạm, nên đứng yên trong đám địch vẫn
  /// mất máu đều sau mỗi lần hết bất tử.
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    switch (other) {
      case Enemy(canTouch: true) when !isInvulnerable:
        takeHit(other.touchDamage);
      case EnemyProjectile(isHarmful: true) when isInvulnerable:
        other.isHarmful = false;
      case EnemyProjectile(isHarmful: true):
        other.owner.remove(other);
        takeHit(other.damage);
        if (other.slowsPlayer) {
          applySlow(Balance.jellySlowFactor, Balance.jellySlowDuration);
        }
    }
  }

  /// Né được đòn vẫn bất tử, để không phải né lại ngay ở frame sau.
  void takeHit(double damage) {
    makeInvulnerable(Balance.hitInvulnerability);
    game.damagePlayer(damage);
  }

  @override
  void render(Canvas canvas) {
    // Nhấp nháy khi bất tử.
    if ((_invulnerableFor * _blinksPerSecond).floor().isOdd) return;
    final image = game.characterImage;
    canvas.drawImageRect(image, image.bounds, _imageRect, _paint);
  }
}
