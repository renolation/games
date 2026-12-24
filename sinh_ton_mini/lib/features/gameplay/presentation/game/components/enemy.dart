import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/balance.dart';
import '../../../domain/enemy_attack_clock.dart';
import '../../../domain/entities/enemy_type.dart';
import '../../../domain/wave.dart';
import '../image_bounds.dart';
import '../survival_game.dart';

/// Địch lấy từ pool, nên mọi trạng thái phải được đặt lại trong [spawn].
class Enemy extends PositionComponent with HasGameReference<SurvivalGame> {
  Enemy() : super(anchor: Anchor.center);

  /// Dừng khi đã lấn vào người chơi một đoạn, để vẫn chạm mà không chồng khít.
  static const _contactRatio = 0.7;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  final Vector2 _step = Vector2.zero();

  /// Phần còn lại của cú đẩy lùi.
  final Vector2 _knock = Vector2.zero();
  final _attackClock = EnemyAttackClock();
  Rect _imageRect = Rect.zero;
  double _hurtLeft = 0;
  EnemyType type = EnemyType.slime;
  late EnemyStats stats;
  double hp = 0;
  double touchDamage = 0;
  double _shotDamage = 0;
  bool _canShoot = false;

  /// Component chỉ rời cây ở frame sau, nên cần cờ này để địch vừa chết không
  /// gây sát thương hay nhận đạn nữa.
  bool isAlive = false;

  /// Chạm vào người chơi có gây sát thương không.
  bool get canTouch => isAlive;

  bool get isWindingUp => _attackClock.isWindingUp;

  void spawn(
    EnemyType type,
    Offset at, {
    required Wave wave,
    required double firstAttackDelay,
  }) {
    prepare(
      type,
      at,
      stats: Balance.enemies[type]!,
      hp: wave.enemyHp(type),
      touchDamage: wave.enemyTouchDamage(type),
    );
    _shotDamage = wave.enemyShotDamage(type);
    _canShoot = wave.canShoot(type);
    _attackClock.reset(firstDelay: firstAttackDelay);
  }

  /// Đặt lại phần chung của mọi loại quái. [type] quyết định hình.
  @protected
  void prepare(
    EnemyType type,
    Offset at, {
    required EnemyStats stats,
    required double hp,
    required double touchDamage,
  }) {
    this.type = type;
    this.stats = stats;
    this.hp = hp;
    this.touchDamage = touchDamage;
    isAlive = true;
    _hurtLeft = 0;
    _knock.setZero();
    _imageRect = Rect.fromCenter(
      center: Offset.zero,
      width: stats.imageWidth,
      height: stats.imageWidth * Balance.enemyImageAspect,
    );
    size.setAll(stats.radius * 2);
    position.setValues(at.dx, at.dy);
  }

  @override
  Future<void> onLoad() async {
    // Passive: địch không va chạm với nhau. Solid: đạn nằm lọt bên trong vẫn
    // tính là trúng.
    await add(
      CircleHitbox(isSolid: true, collisionType: CollisionType.passive),
    );
  }

  /// Nhăn mặt một lát sau khi trúng đạn.
  void showHurt() => _hurtLeft = Balance.enemyHurtTime;

  /// Đẩy ra xa [from].
  void knockBack(Vector2 from) {
    _knock
      ..setFrom(position)
      ..sub(from);
    if (_knock.isZero()) _knock.setValues(0, -1);
    _knock.scaleTo(Balance.knockbackDistance);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame bỏ qua lệnh gỡ một component dùng lại mà chưa kịp gắn vào sân, nên
    // phải gỡ lại ở đây.
    if (!isAlive) return removeFromParent();
    _hurtLeft -= dt;
    act(dt);
  }

  /// Di chuyển và ra đòn trong một frame.
  @protected
  void act(double dt) {
    if (!_knock.isZero()) return _slideBack(dt);
    _attack(dt, position.distanceTo(game.player.position));
    if (_attackClock.isWindingUp) return;
    walkToPlayer(stats.speed * game.enemySpeedFactor * dt);
  }

  /// Đi tối đa [travel] về phía người chơi, dừng khi đã chạm.
  @protected
  void walkToPlayer(double travel) {
    _step
      ..setFrom(game.player.position)
      ..sub(position);
    final distance = _step.length;
    final gap =
        distance - (stats.radius + Balance.playerRadius) * _contactRatio;
    if (gap <= 0) return;
    _step.scale((travel < gap ? travel : gap) / distance);
    position.add(_step);
  }

  void _slideBack(double dt) {
    final part = min(1.0, Balance.knockbackSpeed * dt / _knock.length);
    position.addScaled(_knock, part);
    _knock.scale(1 - part);
  }

  void _attack(double dt, double distance) {
    if (!_canShoot) return;
    final attack = stats.attack;
    final fires = _attackClock.update(
      dt,
      interval: attack.interval,
      canFire: distance <= attack.range && game.enemyFire.hasRoom,
    );
    if (!fires) return;
    game.enemyFire.shoot(
      type,
      attack,
      damage: _shotDamage,
      from: position,
      target: game.player.position,
    );
  }

  @override
  void render(Canvas canvas) {
    final images = game.enemyImages[type]!;
    // Lấy đà là tín hiệu để né nên ưu tiên hơn vẻ trúng đòn.
    final image = _attackClock.isWindingUp
        ? images.shoot
        : _hurtLeft > 0
        ? images.hurt
        : images.idle;
    canvas
      ..translate(width / 2, height / 2)
      ..drawImageRect(image, image.bounds, _imageRect, _paint);
  }
}
