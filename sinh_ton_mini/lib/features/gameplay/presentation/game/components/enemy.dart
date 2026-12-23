import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/enemy_attack_clock.dart';
import '../../../domain/entities/enemy_type.dart';
import '../image_bounds.dart';
import '../survival_game.dart';

/// Địch lấy từ pool, nên mọi trạng thái phải được đặt lại trong [spawn].
class Enemy extends PositionComponent with HasGameReference<SurvivalGame> {
  Enemy() : super(anchor: Anchor.center);

  /// Dừng khi đã lấn vào người chơi một đoạn, để vẫn chạm mà không chồng khít.
  static const _contactRatio = 0.7;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  final Vector2 _step = Vector2.zero();
  final _attackClock = EnemyAttackClock();
  Rect _imageRect = Rect.zero;
  double _hurtLeft = 0;
  EnemyType type = EnemyType.slime;
  late EnemyStats stats;
  double hp = 0;

  /// Component chỉ rời cây ở frame sau, nên cần cờ này để địch vừa chết không
  /// gây sát thương hay nhận đạn nữa.
  bool isAlive = false;

  bool get isWindingUp => _attackClock.isWindingUp;

  void spawn(EnemyType type, Offset at, {required double firstAttackDelay}) {
    this.type = type;
    stats = Balance.enemies[type]!;
    hp = stats.hp;
    isAlive = true;
    _hurtLeft = 0;
    _attackClock.reset(firstDelay: firstAttackDelay);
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

  @override
  void update(double dt) {
    super.update(dt);
    if (!isAlive) return;
    _hurtLeft -= dt;
    final player = game.player;
    _step
      ..setFrom(player.position)
      ..sub(position);
    final distance = _step.length;
    _attack(dt, distance);
    if (_attackClock.isWindingUp) return;
    final gap =
        distance - (stats.radius + Balance.playerRadius) * _contactRatio;
    if (gap <= 0) return;
    final travel = stats.speed * dt;
    _step.scale((travel < gap ? travel : gap) / distance);
    position.add(_step);
  }

  void _attack(double dt, double distance) {
    final attack = stats.attack;
    // Đồng hồ chưa chạy trước mốc này, để độ lệch ngẫu nhiên còn nguyên khi cả
    // đám cùng bắt đầu biết bắn.
    if (game.elapsed < attack.startsFrom) return;
    final fires = _attackClock.update(
      dt,
      interval: attack.interval,
      canFire: distance <= attack.range && game.enemyFire.hasRoom,
    );
    if (!fires) return;
    game.enemyFire.shoot(type, from: position, target: game.player.position);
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
