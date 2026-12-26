import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../core/drawing/game_art.dart';
import '../../../../../core/drawing/svg_path.dart';
import '../../../domain/balance.dart';
import '../../../domain/entities/weapon.dart';
import '../image_bounds.dart';
import '../survival_game.dart';
import 'enemy.dart';

/// Đạn của người chơi. Lấy từ pool, nên mọi trạng thái phải được đặt lại trong
/// [fire].
class Bullet extends PositionComponent
    with HasGameReference<SurvivalGame>, CollisionCallbacks {
  Bullet()
    : super(size: Vector2.all(Balance.bulletRadius * 2), anchor: Anchor.center);

  static const _dartSize = 20.0;
  static final _imagePaint = Paint()..filterQuality = FilterQuality.medium;
  static final _imageRect = Rect.fromCenter(
    center: Offset.zero,
    width: Balance.bulletWidth,
    height: Balance.bulletHeight,
  );
  static final _shaftPaint = Paint()..color = const Color(0xFFD97706);
  static final _headPaint = Paint()..color = const Color(0xFFE2E8F0);
  static final _shaft = parseSvgPath('M-18 -5L-12 -1.5H8V1.5H-12L-18 5Z');
  static final _head = parseSvgPath('M7 -5L18 0L7 5Z');

  final Vector2 _direction = Vector2.zero();

  /// Quái đã trúng viên này, để đạn xuyên không trúng lại ở frame sau.
  final List<Enemy> _struck = [];
  WeaponType _type = WeaponType.pistol;
  double _damage = 0;
  double _distanceLeft = 0;
  int _pierceLeft = 0;
  bool _isSpent = true;

  /// Góc xoay của ảnh. Hitbox tròn nên không cần xoay theo.
  double imageAngle = 0;

  bool get _spins =>
      _type == WeaponType.dart || (_usesSkin && game.skin.bulletSpins);
  bool get _usesSkin => Balance.weapons[_type]!.group == WeaponGroup.gun;

  /// [turn] là góc lệch so với hướng tới [target], cho đạn bắn cùng lúc.
  void fire(
    Weapon weapon, {
    required Vector2 from,
    required Vector2 target,
    required double damage,
    required double range,
    double turn = 0,
  }) {
    _type = weapon.type;
    _damage = damage;
    _pierceLeft = weapon.spec.pierce;
    _struck.clear();
    position.setFrom(from);
    _direction
      ..setFrom(target)
      ..sub(from);
    // Địch đứng trùng chỗ bắn thì hướng nào cũng trúng.
    if (_direction.isZero()) _direction.setValues(0, -1);
    _direction
      ..normalize()
      ..rotate(turn);
    imageAngle = atan2(_direction.y, _direction.x);
    _distanceLeft = range * Balance.bulletTravelPerRange;
    _isSpent = false;
  }

  @override
  Future<void> onLoad() async {
    await add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame bỏ qua lệnh gỡ một component dùng lại mà chưa kịp gắn vào sân, nên
    // phải gỡ lại ở đây.
    if (_isSpent) return removeFromParent();
    final step = Balance.bulletSpeed * dt;
    position.addScaled(_direction, step);
    if (_spins) imageAngle += Balance.bulletSpinSpeed * dt;
    _distanceLeft -= step;
    if (_distanceLeft <= 0) expire();
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (_isSpent || other is! Enemy || !other.isAlive) return;
    if (_struck.contains(other)) return;
    _struck.add(other);
    if (_pierceLeft-- == 0) expire();
    game.hitEnemy(other, _damage, group: Balance.weapons[_type]!.group);
  }

  void expire() {
    if (_isSpent) return;
    _isSpent = true;
    game.bullets.remove(this);
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas
      ..translate(Balance.bulletRadius, Balance.bulletRadius)
      ..rotate(imageAngle);
    switch (_type) {
      case WeaponType.dart:
        GameArt.dart.paint(canvas, _dartSize);
      case WeaponType.crossbow:
        canvas
          ..drawPath(_shaft, _shaftPaint)
          ..drawPath(_head, _headPaint);
      case _:
        final image = game.bulletImage;
        canvas.drawImageRect(image, image.bounds, _imageRect, _imagePaint);
    }
  }
}
