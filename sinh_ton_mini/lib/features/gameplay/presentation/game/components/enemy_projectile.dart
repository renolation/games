import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/entities/enemy_type.dart';
import '../image_bounds.dart';
import '../survival_game.dart';
import '../systems/enemy_fire.dart';

/// Đạn của quái: bay thẳng, không đuổi theo. Lấy từ pool, nên mọi trạng thái
/// phải được đặt lại trong [fire]. Va chạm do người chơi xử lý.
class EnemyProjectile extends PositionComponent
    with HasGameReference<SurvivalGame> {
  EnemyProjectile() : super(anchor: Anchor.center);

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  final Vector2 _velocity = Vector2.zero();
  EnemyType _type = EnemyType.slime;
  double _speed = 0;
  double _distanceLeft = 0;
  double _imageAngle = 0;
  Rect _imageRect = Rect.zero;

  /// Còn gây sát thương được. Tắt khi đã trúng, hoặc khi chạm người chơi đang
  /// bất tử: viên đó xuyên qua luôn, không chờ hết bất tử để trúng.
  bool isHarmful = false;

  /// Nơi đếm viên này.
  late EnemyFire owner;
  double damage = 0;

  /// Đạn Sứa Độc làm chậm người chơi khi trúng.
  bool get slowsPlayer => _type == EnemyType.poisonJelly;

  /// [type] chỉ quyết định hình của viên đạn.
  void fire(
    EnemyType type,
    EnemyAttack attack, {
    required double damage,
    required Vector2 from,
    required Vector2 target,
  }) {
    _type = type;
    this.damage = damage;
    _speed = attack.speed;
    size.setAll(attack.radius * 2);
    position.setFrom(from);
    _velocity
      ..setFrom(target)
      ..sub(from);
    if (_velocity.isZero()) _velocity.setValues(0, -1);
    _velocity.scaleTo(attack.speed);
    _imageAngle = atan2(_velocity.y, _velocity.x);
    final imageWidth = attack.radius * Balance.projectileWidthPerRadius;
    _imageRect = Rect.fromCenter(
      center: Offset.zero,
      width: imageWidth,
      height: imageWidth * Balance.projectileAspect,
    );
    _distanceLeft = Balance.projectileMaxDistance;
    isHarmful = true;
  }

  @override
  Future<void> onLoad() async {
    // Passive: chỉ người chơi và đạn người chơi dò va chạm, và đạn người chơi
    // bỏ qua mọi thứ không phải quái.
    await add(
      CircleHitbox(isSolid: true, collisionType: CollisionType.passive),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame bỏ qua lệnh gỡ một component dùng lại mà chưa kịp gắn vào sân, nên
    // phải gỡ lại ở đây.
    if (!owner.projectiles.contains(this)) return removeFromParent();
    position.addScaled(_velocity, dt);
    _distanceLeft -= _speed * dt;
    if (_distanceLeft <= 0) owner.remove(this);
  }

  @override
  void render(Canvas canvas) {
    final image = game.enemyImages[_type]!.projectile;
    canvas
      ..translate(width / 2, height / 2)
      ..rotate(_imageAngle)
      ..drawImageRect(image, image.bounds, _imageRect, _paint);
  }
}
