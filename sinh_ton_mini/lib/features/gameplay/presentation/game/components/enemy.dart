import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/balance.dart';
import '../../../domain/rig/affine2d.dart';
import '../../../domain/rig/anim_spec.dart';
import '../../../domain/rig/rig_def.dart';
import '../../../domain/enemy_attack_clock.dart';
import '../../../domain/entities/enemy_type.dart';
import '../../../domain/wave.dart';
import '../image_bounds.dart';
import '../survival_game.dart';
import 'burst_effects.dart';
import 'hazard.dart';

/// Các giai đoạn lao của Xe Máy Điên.
enum _BikePhase { roam, windup, charge }

/// Địch lấy từ pool, nên mọi trạng thái phải được đặt lại trong [spawn].
class Enemy extends PositionComponent with HasGameReference<SurvivalGame> {
  Enemy() : super(anchor: Anchor.center);

  /// Dừng khi đã lấn vào người chơi một đoạn, để vẫn chạm mà không chồng khít.
  static const _contactRatio = 0.7;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;
  static final _tintPaint = Paint()..filterQuality = FilterQuality.medium;

  final Vector2 _step = Vector2.zero();

  /// Phần còn lại của cú đẩy lùi.
  final Vector2 _knock = Vector2.zero();
  final _attackClock = EnemyAttackClock();
  Rect _imageRect = Rect.zero;
  double _hurtLeft = 0;

  /// Thời gian còn lại của cú nén/giãn khi chết (chỉ để vẽ, không tương tác).
  double _dying = 0;

  /// Đồng hồ riêng cho hoạt ảnh nền (ốc trườn, muỗi vỗ cánh, sầu riêng phồng).
  double _animTime = 0;

  /// Số cụm khói đã xả trong lần rồ ga này của Xe Máy Điên.
  int _smokePuffs = 0;
  EnemyType type = EnemyType.slime;
  late EnemyStats stats;
  double hp = 0;
  double touchDamage = 0;
  double _shotDamage = 0;
  bool _canShoot = false;

  // Trạng thái hành vi riêng của quái bản đồ 2–5, đặt lại trong [spawn].
  final Vector2 _aim = Vector2.zero();
  _BikePhase _bikePhase = _BikePhase.roam;
  double _behaviorTimer = 0;

  /// Đang lấy đà, hiện hình lao để báo trước.
  bool _telegraph = false;

  /// Component chỉ rời cây ở frame sau, nên cần cờ này để địch vừa chết không
  /// gây sát thương hay nhận đạn nữa.
  bool isAlive = false;

  /// Chạm vào người chơi có gây sát thương không.
  bool get canTouch => isAlive;

  /// Vũ khí người chơi có đánh trúng được không. Trùm đang rơi thì chưa.
  bool get canBeHit => isAlive;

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
    _aim.setZero();
    _bikePhase = _BikePhase.roam;
    // Xe Máy nghỉ một nhịp trước khi lao lần đầu.
    _behaviorTimer = type == EnemyType.crazyBike
        ? Balance.bikeChargeCooldown
        : 0;
    _telegraph = false;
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
    _dying = 0;
    _animTime = 0;
    _smokePuffs = 0;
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

  /// Hết máu: ngừng tương tác ngay nhưng chơi nốt cú nén/giãn trước khi rời sân.
  void die() {
    isAlive = false;
    _dying = AnimSpec.deathDuration;
  }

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
    if (!isAlive) {
      if (_dying > 0) {
        _dying -= dt;
        if (_dying <= 0) removeFromParent();
        return;
      }
      return removeFromParent();
    }
    _hurtLeft -= dt;
    _animTime += dt;
    act(dt);
  }

  /// Di chuyển và ra đòn trong một frame.
  @protected
  void act(double dt) {
    if (!_knock.isZero()) return _slideBack(dt);
    switch (type) {
      case EnemyType.durianBomb:
        _actDurian(dt);
      case EnemyType.crazyBike:
        _actBike(dt);
      case EnemyType.willOWisp:
        _actWisp(dt);
      default:
        _actChase(dt);
    }
  }

  /// Hành vi chung: ra đòn rồi đi tới người chơi.
  void _actChase(double dt) {
    _attack(dt, position.distanceTo(game.player.position));
    if (_attackClock.isWindingUp) return;
    walkToPlayer(stats.speed * game.enemySpeedFactor * dt);
  }

  /// Sầu Riêng Nổ: tới sát người chơi thì nổ.
  void _actDurian(double dt) {
    if (position.distanceTo(game.player.position) <=
        Balance.durianTriggerRange) {
      return _explode();
    }
    walkToPlayer(stats.speed * game.enemySpeedFactor * dt);
  }

  void _explode() {
    final player = game.player;
    if (!player.isInvulnerable &&
        position.distanceTo(player.position) <= Balance.durianExplodeRadius) {
      player.takeHit(Balance.durianExplodeDamage, from: position);
    }
    game.spawnHazard(
      position.clone(),
      kind: HazardKind.smell,
      radius: Balance.smellRadius,
      dps: Balance.smellDamagePerSecond,
      duration: Balance.smellDuration,
    );
    game.despawnEnemy(this);
  }

  /// Xe Máy Điên: rồ ga rồi lao thẳng theo hướng đã nhắm.
  void _actBike(double dt) {
    switch (_bikePhase) {
      case _BikePhase.roam:
        _behaviorTimer -= dt;
        final ready = _behaviorTimer <= 0;
        final near =
            position.distanceTo(game.player.position) <=
            Balance.bikeTriggerRange;
        if (ready && near) {
          _bikePhase = _BikePhase.windup;
          _behaviorTimer = Balance.bikeWindup;
          _telegraph = true;
          _smokePuffs = 0;
        } else {
          walkToPlayer(stats.speed * game.enemySpeedFactor * dt);
        }
      case _BikePhase.windup:
        _behaviorTimer -= dt;
        _emitBikeSmoke();
        if (_behaviorTimer > 0) return;
        _aim
          ..setFrom(game.player.position)
          ..sub(position);
        if (_aim.isZero()) _aim.setValues(0, -1);
        _aim.normalize();
        _bikePhase = _BikePhase.charge;
        _behaviorTimer = Balance.bikeChargeDuration;
        _telegraph = false;
      case _BikePhase.charge:
        _behaviorTimer -= dt;
        position.addScaled(_aim, Balance.bikeChargeSpeed * dt);
        _clampToArena();
        if (_behaviorTimer <= 0) {
          _bikePhase = _BikePhase.roam;
          _behaviorTimer = Balance.bikeChargeCooldown;
        }
    }
  }

  /// Xả dần 3 cụm khói trong lúc Xe Máy Điên rồ ga.
  void _emitBikeSmoke() {
    final progress = (1 - _behaviorTimer / Balance.bikeWindup).clamp(0.0, 1.0);
    final want = (progress * AnimSpec.bikeSmokePuffs).floor();
    while (_smokePuffs < want && _smokePuffs < AnimSpec.bikeSmokePuffs) {
      game.world.add(
        DeathPop(
          center: position.clone(),
          radius: stats.radius * 0.6,
          color: const Color(0xFFBFC4D0),
          random: game.random,
          sparks: 4,
          duration: 0.4,
        ),
      );
      _smokePuffs++;
    }
  }

  /// Ma Trơi: vừa đuổi vừa để lại vệt lửa xanh.
  void _actWisp(double dt) {
    _behaviorTimer -= dt;
    if (_behaviorTimer <= 0) {
      _behaviorTimer = Balance.wispDropInterval;
      game.spawnHazard(
        position.clone(),
        kind: HazardKind.fire,
        radius: Balance.wispFireRadius,
        dps: Balance.wispFireDamagePerSecond,
        duration: Balance.wispFireDuration,
      );
    }
    walkToPlayer(stats.speed * game.enemySpeedFactor * dt);
  }

  void _clampToArena() {
    final r = stats.radius;
    position.setValues(
      position.x.clamp(r, Balance.arenaSize - r),
      position.y.clamp(r, Balance.arenaSize - r),
    );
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
    // Muỗi vẽ bằng rig (hai cánh) khi còn sống; lúc chết dùng ảnh đơn để nén/giãn.
    if (type == EnemyType.bat && _dying <= 0) return _renderMosquito(canvas);

    final images = game.enemyImages[type]!;
    // Lấy đà là tín hiệu để né nên ưu tiên hơn vẻ trúng đòn.
    final image = (_attackClock.isWindingUp || _telegraph)
        ? images.shoot
        : _hurtLeft > 0
        ? images.hurt
        : images.idle;
    canvas.translate(width / 2, height / 2);
    if (_dying > 0) {
      // Vươn → bẹp xuống chân → mờ dần.
      final t = 1 - _dying / AnimSpec.deathDuration;
      final (sx, sy) = _deathScale(t);
      final footY = _imageRect.height / 2;
      canvas
        ..translate(0, footY)
        ..scale(sx, sy)
        ..translate(0, -footY);
      _paint.color = Color.fromARGB(
        (255 * _deathAlpha(t)).round(),
        255,
        255,
        255,
      );
      canvas.drawImageRect(image, image.bounds, _imageRect, _paint);
      return;
    }

    // Hoạt ảnh nền theo loại quái (ốc trườn, sầu riêng phồng, xe rồ ga).
    var tint = 0.0;
    switch (type) {
      case EnemyType.slime:
        _applySnail(canvas);
      case EnemyType.durianBomb:
        tint = _applyDurian(canvas);
      case EnemyType.crazyBike:
        _applyBike(canvas);
      default:
        break;
    }
    if (_hurtLeft > 0) {
      final j =
          1 +
          AnimSpec.enemyJolt *
              (_hurtLeft / AnimSpec.enemyJoltTime).clamp(0.0, 1.0);
      canvas.scale(j, j);
    }
    _paint.color = const Color(0xFFFFFFFF);
    canvas.drawImageRect(image, image.bounds, _imageRect, _paint);
    if (tint > 0) {
      _tintPaint.colorFilter = ColorFilter.mode(
        Color.fromARGB((tint * 150).round(), 255, 255, 255),
        BlendMode.srcATop,
      );
      canvas.drawImageRect(image, image.bounds, _imageRect, _tintPaint);
    }
  }

  /// Ốc trườn: co giãn quanh chân theo nhịp chậm.
  void _applySnail(Canvas canvas) {
    final e = _pingPong(0, 1, _animTime, AnimSpec.snailPeriod / 2);
    final footY = _imageRect.height / 2;
    canvas
      ..translate(0, footY)
      ..scale(
        lerpDouble(1, AnimSpec.snailStretchX, e)!,
        lerpDouble(1, AnimSpec.snailStretchY, e)!,
      )
      ..translate(0, -footY);
  }

  /// Sầu riêng phồng to và rung nhanh dần khi tới gần người chơi, chớp sáng ngay
  /// trước khi nổ. Trả về độ chớp trắng 0..1.
  double _applyDurian(Canvas canvas) {
    final d = position.distanceTo(game.player.position);
    final near =
        ((AnimSpec.durianPulseRange - d) /
                (AnimSpec.durianPulseRange - Balance.durianTriggerRange))
            .clamp(0.0, 1.0);
    if (near <= 0) return 0;
    final wobble = 0.5 + 0.5 * sin(_animTime * (6 + near * 30));
    final bulge =
        lerpDouble(AnimSpec.durianBulgeBase, AnimSpec.durianBulge, near)! *
        (1 + 0.02 * wobble);
    final footY = _imageRect.height / 2;
    canvas
      ..translate(0, footY)
      ..scale(bulge)
      ..translate(0, -footY);
    return near > 0.82 ? wobble : 0;
  }

  /// Xe Máy Điên rồ ga: rung ngang và bốc đầu dần trong lúc báo trước.
  void _applyBike(Canvas canvas) {
    if (!_telegraph || _bikePhase != _BikePhase.windup) return;
    final progress = (1 - _behaviorTimer / Balance.bikeWindup).clamp(0.0, 1.0);
    final footY = _imageRect.height / 2;
    canvas
      ..translate(AnimSpec.bikeShake * sin(_animTime * 60), 0)
      ..translate(0, footY)
      ..rotate(AnimSpec.bikeWheelieDeg * progress * pi / 180)
      ..translate(0, -footY);
  }

  /// Muỗi: vẽ các lớp rig với hai cánh vỗ và thân chao ngang.
  void _renderMosquito(Canvas canvas) {
    final rig = game.batRig;
    final state = (_attackClock.isWindingUp || _telegraph)
        ? 'shoot'
        : _hurtLeft > 0
        ? 'hurt'
        : 'idle';
    final layers = game.batLayers[state]!;
    final first = layers.first;
    final swayPx =
        AnimSpec.mosqSway *
        sin(2 * pi * _animTime / AnimSpec.mosqSwayPeriod) *
        _imageRect.width /
        rig.viewBoxW;
    canvas.translate(width / 2 + swayPx, height / 2);
    if (_hurtLeft > 0) {
      final j =
          1 +
          AnimSpec.enemyJolt *
              (_hurtLeft / AnimSpec.enemyJoltTime).clamp(0.0, 1.0);
      canvas.scale(j, j);
    }
    final jointA = {
      'wingL': Affine2D.rotationDeg(
        _pingPong(
          AnimSpec.mosqWingLMin,
          AnimSpec.mosqWingLMax,
          _animTime,
          AnimSpec.mosqWingHalf,
        ),
      ),
      'wingR': Affine2D.rotationDeg(
        _pingPong(
          AnimSpec.mosqWingRMin,
          AnimSpec.mosqWingRMax,
          _animTime,
          AnimSpec.mosqWingHalf,
        ),
      ),
    };
    final vbToCell = rig.viewBoxToCell(
      cellW: _imageRect.width,
      cellH: _imageRect.height,
      cellCenterX: 0,
      cellCenterY: 0,
    );
    final imgToVb = rig.imageToViewBox(
      first.width.toDouble(),
      first.height.toDouble(),
    );
    _paint.color = const Color(0xFFFFFFFF);
    for (var i = 0; i < rig.layers.length; i++) {
      final m = layerDrawMatrix(
        rig.layers[i],
        jointA,
        viewBoxToCell: vbToCell,
        imageToViewBox: imgToVb,
      );
      canvas
        ..save()
        ..transform(m.toMatrix4Storage())
        ..drawImage(layers[i], Offset.zero, _paint)
        ..restore();
    }
  }

  /// Đi rồi về giữa [a] và [b], mỗi chiều dài [half] giây, làm mềm hai đầu.
  static double _pingPong(double a, double b, double t, double half) {
    final p = (t / (2 * half)) % 1.0;
    final tri = p < 0.5 ? p * 2 : 2 - p * 2;
    final e = tri * tri * (3 - 2 * tri);
    return a + (b - a) * e;
  }

  static (double, double) _deathScale(double t) {
    if (t < AnimSpec.deathSquashAt) {
      final k = t / AnimSpec.deathSquashAt;
      return (
        lerpDouble(AnimSpec.deathStretchX, AnimSpec.deathSquashX, k)!,
        lerpDouble(AnimSpec.deathStretchY, AnimSpec.deathSquashY, k)!,
      );
    }
    return (AnimSpec.deathSquashX, AnimSpec.deathSquashY);
  }

  static double _deathAlpha(double t) {
    if (t < AnimSpec.deathSquashAt) return 1;
    return lerpDouble(
      1,
      0,
      (t - AnimSpec.deathSquashAt) / (1 - AnimSpec.deathSquashAt),
    )!;
  }
}
