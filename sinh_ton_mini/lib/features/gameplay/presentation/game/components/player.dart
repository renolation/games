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

  static final _shadowPaint = Paint()..color = const Color(0x4D000000);
  static final _flashPaint = Paint()..filterQuality = FilterQuality.medium;

  /// Pivot (gần bàn chân) để nén/giãn và nghiêng neo tại đó.
  static const _pivot = Offset(Balance.playerRadius, Balance.playerRadius + 24);

  /// Hướng đi, độ dài từ 0 (đứng yên) đến 1 (hết tốc độ).
  final Vector2 direction = Vector2.zero();
  double speed = Balance.playerSpeed;
  double _invulnerableFor = 0;
  double _slowFor = 0;
  double _slowFactor = 1;
  double _flashFor = 0;

  // Trạng thái hoạt ảnh (chỉ để vẽ).
  double _stride = 0; // pha bước nhảy, 0..1
  double _breath = 0; // pha thở khi đứng yên
  double _moving = 0; // mức di chuyển đã làm mượt, 0..1
  bool _facingLeft = false;

  bool get isInvulnerable => _invulnerableFor > 0;

  void reset() {
    direction.setZero();
    position.setAll(Balance.arenaSize / 2);
    _invulnerableFor = 0;
    _slowFor = 0;
    _slowFactor = 1;
    _flashFor = 0;
    _stride = 0;
    _breath = 0;
    _moving = 0;
    _facingLeft = false;
  }

  void makeInvulnerable(double seconds) =>
      _invulnerableFor = max(_invulnerableFor, seconds);

  /// Chớp đỏ ngắn khi vừa trúng đòn.
  void flashHit() => _flashFor = Balance.flashOnHit;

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
    _flashFor = max(0, _flashFor - dt);

    const nearest = Balance.playerRadius;
    const furthest = Balance.arenaSize - Balance.playerRadius;
    final step = speed * (_slowFor > 0 ? _slowFactor : 1) * dt;
    position.setValues(
      (position.x + direction.x * step).clamp(nearest, furthest),
      (position.y + direction.y * step).clamp(nearest, furthest),
    );
    _advanceAnimation(dt);
  }

  /// Cập nhật pha hoạt ảnh từ hướng đi. Không ảnh hưởng va chạm hay vị trí.
  void _advanceAnimation(double dt) {
    final target = min(1, direction.length);
    // Làm mượt để không giật khi vừa bấm hay vừa thả cần.
    _moving += (target - _moving) * min(1, dt * 12);
    if (direction.x.abs() > 0.05) _facingLeft = direction.x < 0;
    _stride = (_stride + dt / Balance.walkCycle * target) % 1;
    _breath = (_breath + dt / Balance.idleCycle) % 1;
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

    // Bước nhảy: lên ở đỉnh (bounce=1), nén ở chạm đất (bounce=0).
    final bounce = sin(_stride * pi);
    final hop = Balance.walkHopHeight * bounce * _moving;
    final ground = (1 - bounce) * _moving;
    final idle = Balance.idleBreath * sin(_breath * 2 * pi) * (1 - _moving);
    final sy = 1 - Balance.walkSquash * ground + idle;
    final sx = 1 + Balance.walkSquash * 0.6 * ground - idle;
    final lean =
        Balance.walkLeanRadians * direction.x.clamp(-1.0, 1.0) * _moving;
    final flip = _facingLeft ? -1.0 : 1.0;

    // Bóng nằm trên mặt đất; hẹp và nhạt hơn khi nhảy cao.
    final shadowWidth =
        Balance.playerShadowWidth * (1 - 0.4 * bounce * _moving);
    _shadowPaint.color = Color.fromARGB(
      (0x4D * (1 - 0.5 * bounce * _moving)).round(),
      0,
      0,
      0,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(_pivot.dx, _pivot.dy + 2),
        width: shadowWidth,
        height: shadowWidth * 0.34,
      ),
      _shadowPaint,
    );

    canvas
      ..save()
      ..translate(0, -hop)
      ..translate(_pivot.dx, _pivot.dy)
      ..rotate(lean)
      ..scale(sx, sy)
      // Lật ngang để quay mặt theo hướng chạy; nằm trong phép nghiêng nên không
      // làm đảo chiều nghiêng.
      ..scale(flip, 1)
      ..translate(-_pivot.dx, -_pivot.dy);
    canvas.drawImageRect(image, image.bounds, _imageRect, _paint);
    // Phủ đỏ lên đúng phần đục của ảnh khi vừa trúng đòn.
    if (_flashFor > 0) {
      _flashPaint.colorFilter = ColorFilter.mode(
        Color.fromARGB(
          (200 * _flashFor / Balance.flashOnHit).round(),
          255,
          80,
          80,
        ),
        BlendMode.srcATop,
      );
      canvas.drawImageRect(image, image.bounds, _imageRect, _flashPaint);
    }
    canvas.restore();
  }
}
