import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/boss_pattern.dart';
import '../../../domain/entities/enemy_type.dart';
import '../../../domain/rig/anim_spec.dart';
import 'burst_effects.dart';
import 'charge_warning.dart';
import 'enemy.dart';
import 'fire_sweep.dart';
import 'fruit_bomb.dart';
import 'slam_warning.dart';
import 'water_orb.dart';

/// Các giai đoạn lao của Xe Buýt Số 0.
enum _BusPhase { idle, warn, charge, gap }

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
  double _specialTimer = 0;

  /// Rơi xuống đáp lúc xuất hiện: đang rơi thì chưa ra đòn và chưa bị đánh;
  /// [_settleLeft] là cú bẹp nhẹ sau khi chạm đất (chỉ hình).
  double _dropLeft = 0;
  double _settleLeft = 0;

  // Trạng thái lao của Xe Buýt Số 0.
  final Vector2 _busDir = Vector2.zero();
  _BusPhase _busPhase = _BusPhase.idle;
  double _busTimer = 0;
  int _busChargesLeft = 0;
  ChargeWarning? _chargeWarning;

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
    _dropLeft = AnimSpec.bossDropTime;
    _settleLeft = 0;
    _lift = AnimSpec.bossDropHeight;
    _specialTimer = Balance.bossSpecialInterval;
    _busPhase = _BusPhase.idle;
    _busTimer = 0;
    _busChargesLeft = 0;
    _busDir.setZero();
  }

  /// Đang bay (nhảy dậm hoặc đang rơi lúc đáp) thì không chạm vào ai.
  @override
  bool get canTouch => isAlive && _lift == 0;

  /// Đang rơi lúc xuất hiện thì vũ khí người chơi chưa đánh trúng được.
  @override
  bool get canBeHit => isAlive && _dropLeft <= 0;

  @override
  void knockBack(Vector2 from) {}

  @override
  void act(double dt) {
    if (_dropLeft > 0) return _drop(dt);
    if (_settleLeft > 0) _settleLeft = max(0, _settleLeft - dt);
    switch (_mapIndex) {
      case 1:
        _actFruitKing(dt);
      case 2:
        _actBus(dt);
      case 3:
        _actSerpent(dt);
      case 4:
        _actOgre(dt);
      default:
        _actSnailKing(dt);
    }
  }

  /// Bản đồ 1 — Vua Ốc Bươu: bắn nhớt tỏa tròn và nhảy dậm.
  void _actSnailKing(double dt) {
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

  /// Bắn nhớt tỏa tròn theo nhịp rồi đi tới người chơi. Dùng chung cho các trùm
  /// không nhảy dậm.
  void _shootAndChase(double dt) {
    if (_pattern.update(dt).shoots) _shootAround();
    walkToPlayer(stats.speed * dt);
  }

  /// Khi tới nhịp chiêu riêng thì gọi [move] rồi đặt lại đồng hồ.
  bool _specialDue(double dt) {
    _specialTimer -= dt;
    if (_specialTimer > 0) return false;
    _specialTimer = Balance.bossSpecialInterval;
    return true;
  }

  /// Bản đồ 2 — Vua Sầu Riêng: thả vòng trái nổ quanh người chơi.
  void _actFruitKing(double dt) {
    _shootAndChase(dt);
    if (_specialDue(dt)) _dropFruit();
  }

  void _dropFruit() {
    final player = game.player.position;
    for (var i = 0; i < Balance.fruitBombCount; i++) {
      final angle = game.random.nextDouble() * 2 * pi;
      final distance = game.random.nextDouble() * Balance.fruitBombSpread;
      final at = Vector2(cos(angle), sin(angle))
        ..scale(distance)
        ..add(player);
      _clampToArena(at);
      game.addBossAttack(FruitBomb(at));
    }
  }

  void _clampToArena(Vector2 point) {
    const margin = 40.0;
    point.setValues(
      point.x.clamp(margin, Balance.arenaSize - margin),
      point.y.clamp(margin, Balance.arenaSize - margin),
    );
  }

  /// Bản đồ 3 — Xe Buýt Số 0: lao thẳng nhiều lần, mỗi lần có vệt đỏ báo trước.
  void _actBus(double dt) {
    switch (_busPhase) {
      case _BusPhase.idle:
        _shootAndChase(dt);
        if (_specialDue(dt)) {
          _busChargesLeft = Balance.busChargeCount;
          _startBusWarn();
        }
      case _BusPhase.warn:
        _busTimer -= dt;
        if (_busTimer <= 0) _startBusCharge();
      case _BusPhase.charge:
        _busTimer -= dt;
        position.addScaled(_busDir, Balance.busChargeSpeed * dt);
        final clamped = position.clone();
        _clampToArena(clamped);
        position.setFrom(clamped);
        if (_busTimer <= 0) {
          _busChargesLeft--;
          if (_busChargesLeft > 0) {
            _busPhase = _BusPhase.gap;
            _busTimer = Balance.busChargeGap;
          } else {
            _busPhase = _BusPhase.idle;
          }
        }
      case _BusPhase.gap:
        _busTimer -= dt;
        if (_busTimer <= 0) _startBusWarn();
    }
  }

  void _startBusWarn() {
    _busDir
      ..setFrom(game.player.position)
      ..sub(position);
    if (_busDir.isZero()) _busDir.setValues(0, -1);
    _busDir.normalize();
    _clearChargeWarning();
    final warning = _chargeWarning = ChargeWarning(
      start: position,
      direction: _busDir,
      length: Balance.busChargeReach,
      width: Balance.busChargeWidth,
    );
    game.world.add(warning);
    _busPhase = _BusPhase.warn;
    _busTimer = Balance.busWarn;
  }

  void _startBusCharge() {
    _clearChargeWarning();
    _busPhase = _BusPhase.charge;
    _busTimer = Balance.busChargeDuration;
  }

  void _clearChargeWarning() {
    _chargeWarning?.removeFromParent();
    _chargeWarning = null;
  }

  /// Bản đồ 4 — Thuồng Luồng: phun cầu nước lớn dần về phía người chơi.
  void _actSerpent(double dt) {
    _shootAndChase(dt);
    if (_specialDue(dt)) _spewWater();
  }

  void _spewWater() {
    final toPlayer = game.player.position - position;
    if (toPlayer.isZero()) toPlayer.setValues(0, 1);
    final base = atan2(toPlayer.y, toPlayer.x);
    const fan = pi / 9;
    for (var i = 0; i < Balance.waterOrbCount; i++) {
      final angle = base + (i - (Balance.waterOrbCount - 1) / 2) * fan;
      final velocity = Vector2(cos(angle), sin(angle))
        ..scale(Balance.waterOrbSpeed);
      game.addBossAttack(WaterOrb(position.clone(), velocity));
    }
  }

  /// Bản đồ 5 — Chằn Tinh: quét lửa thành một dải vùng theo cung về phía người
  /// chơi.
  void _actOgre(double dt) {
    _shootAndChase(dt);
    if (_specialDue(dt)) {
      final toPlayer = game.player.position - position;
      if (toPlayer.isZero()) toPlayer.setValues(0, 1);
      game.addBossAttack(
        FireSweep(position.clone(), atan2(toPlayer.y, toPlayer.x)),
      );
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

  /// Rơi từ trên xuống rồi đáp: bẹp nhẹ, tung bụi vàng và làm rung sân.
  void _drop(double dt) {
    _dropLeft -= dt;
    final t = 1 - (_dropLeft / AnimSpec.bossDropTime).clamp(0.0, 1.0);
    _lift = AnimSpec.bossDropHeight * (1 - t * t); // rơi nhanh dần
    if (_dropLeft <= 0) {
      _dropLeft = 0;
      _lift = 0;
      _settleLeft = AnimSpec.bossDropSettle;
      game.shake(Balance.shakeSlam, duration: AnimSpec.bossDropShake);
      game.world.add(
        DeathPop(
          center: position.clone(),
          radius: stats.radius * 1.2,
          color: const Color(0xFFFFD60A),
          random: game.random,
          sparks: AnimSpec.bossDropDust,
        ),
      );
    }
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
    _dropLeft = 0;
    _settleLeft = 0;
    clearWarning();
    _clearChargeWarning();
    _busPhase = _BusPhase.idle;
  }

  void clearWarning() {
    _warning?.removeFromParent();
    _warning = null;
  }

  @override
  void onRemove() {
    clearWarning();
    _clearChargeWarning();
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
    canvas.translate(width / 2, height / 2);
    if (_settleLeft > 0) {
      // Bẹp xuống chân rồi về khi vừa đáp.
      final k = _settleLeft / AnimSpec.bossDropSettle; // 1 → 0
      final sx = lerpDouble(1, AnimSpec.bossSquashX, k)!;
      final sy = lerpDouble(1, AnimSpec.bossSquashY, k)!;
      final footY = h / 2;
      canvas
        ..translate(0, footY)
        ..scale(sx, sy)
        ..translate(0, -footY);
    }
    canvas.drawImageRect(image, src, dst, _paint);
  }
}
