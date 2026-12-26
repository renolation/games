import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/rig/affine2d.dart';
import '../../../domain/rig/anim_spec.dart';
import '../../../domain/rig/character_pose.dart';
import '../../../domain/rig/rig_def.dart';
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

  /// Tâm ô vẽ nhân vật, trùng tâm hitbox.
  static const _cellCenter = Balance.playerRadius;

  static final _layerPaint = Paint()..filterQuality = FilterQuality.medium;
  static final _flashPaint = Paint()..filterQuality = FilterQuality.medium;
  static final _shadowPaint = Paint();
  static final _dustPaint = Paint();

  /// Hướng đi, độ dài từ 0 (đứng yên) đến 1 (hết tốc độ).
  final Vector2 direction = Vector2.zero();
  double speed = Balance.playerSpeed;
  double _invulnerableFor = 0;
  double _slowFor = 0;
  double _slowFactor = 1;

  // Trúng đòn (chỉ hình): chớp trắng và giật lùi theo hướng bị đánh.
  double _hitFor = 0;
  final Vector2 _hitDir = Vector2.zero();
  Vector2? _lastHitFrom;

  /// Phình nhẹ một nhịp khi vừa nhặt ngọc (chỉ hình).
  double _bulgeFor = 0;

  /// Nhảy lên một nhịp khi lên cấp (chỉ hình).
  double _jumpFor = 0;

  // Trạng thái hoạt ảnh (chỉ để vẽ).
  double _movePhase = 0; // 0..1 trên một chu kỳ bước
  double _idleSeconds = 0; // thời gian cho nhịp đứng yên
  double _moving = 0; // mức di chuyển đã làm mượt, 0..1
  bool _facingLeft = false;

  // Biến đổi nền (hệ viewBox ↔ ô vẽ), tính một lần khi có rig.
  Affine2D? _vbToCell;
  Affine2D? _imgToVb;

  bool get isInvulnerable => _invulnerableFor > 0;

  void reset() {
    direction.setZero();
    position.setAll(Balance.arenaSize / 2);
    _invulnerableFor = 0;
    _slowFor = 0;
    _slowFactor = 1;
    _hitFor = 0;
    _hitDir.setZero();
    _lastHitFrom = null;
    _bulgeFor = 0;
    _jumpFor = 0;
    _movePhase = 0;
    _idleSeconds = 0;
    _moving = 0;
    _facingLeft = false;
  }

  void makeInvulnerable(double seconds) =>
      _invulnerableFor = max(_invulnerableFor, seconds);

  /// Chớp trắng và giật lùi khi vừa trúng đòn. Hướng giật lấy từ nguồn gây hại
  /// đặt trong [takeHit].
  void flashHit() {
    _hitFor = AnimSpec.hitFlash;
    final from = _lastHitFrom;
    if (from != null && position.distanceToSquared(from) > 0) {
      _hitDir
        ..setFrom(position - from)
        ..normalize();
    } else {
      _hitDir.setZero();
    }
  }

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
    _hitFor = max(0, _hitFor - dt);
    _bulgeFor = max(0, _bulgeFor - dt);
    _jumpFor = max(0, _jumpFor - dt);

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
    // Chạy thẳng lên/xuống thì giữ hướng mặt cũ; chỉ đổi khi có thành phần ngang.
    if (direction.x.abs() > 0.05) _facingLeft = direction.x < 0;
    _movePhase = (_movePhase + dt / strideDuration(_moving)) % 1;
    _idleSeconds += dt;
  }

  /// Flame gọi hàm này ở mọi frame còn chạm, nên đứng yên trong đám địch vẫn
  /// mất máu đều sau mỗi lần hết bất tử.
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    switch (other) {
      case Enemy(canTouch: true) when !isInvulnerable:
        takeHit(other.touchDamage, from: other.position);
      case EnemyProjectile(isHarmful: true) when isInvulnerable:
        other.isHarmful = false;
      case EnemyProjectile(isHarmful: true):
        final from = other.position.clone();
        other.owner.remove(other);
        takeHit(other.damage, from: from);
        if (other.slowsPlayer) {
          applySlow(Balance.jellySlowFactor, Balance.jellySlowDuration);
        }
    }
  }

  /// Phình nhẹ một nhịp khi vừa nhặt ngọc.
  void bulge() => _bulgeFor = AnimSpec.playerBulgeTime;

  /// Nhảy lên một nhịp khi lên cấp.
  void jump() => _jumpFor = AnimSpec.levelUpJumpTime;

  /// Né được đòn vẫn bất tử, để không phải né lại ngay ở frame sau. [from] là vị
  /// trí nguồn gây hại, dùng cho hướng giật lùi khi vẽ.
  void takeHit(double damage, {Vector2? from}) {
    _lastHitFrom = from;
    makeInvulnerable(Balance.hitInvulnerability);
    game.damagePlayer(damage);
  }

  void _ensureTransforms() {
    if (_vbToCell != null) return;
    final rig = game.playerRig;
    final first = game.playerLayers.first;
    _imgToVb = rig.imageToViewBox(
      first.width.toDouble(),
      first.height.toDouble(),
    );
    _vbToCell = rig.viewBoxToCell(
      cellW: Balance.characterWidth,
      cellH: Balance.characterHeight,
      cellCenterX: _cellCenter,
      cellCenterY: _cellCenter,
    );
  }

  @override
  void render(Canvas canvas) {
    // Nhấp nháy khi bất tử.
    if ((_invulnerableFor * _blinksPerSecond).floor().isOdd) return;
    _ensureTransforms();
    final vbToCell = _vbToCell!;
    final imgToVb = _imgToVb!;
    final layers = game.playerRig.layers;
    final images = game.playerLayers;

    final joints = characterJointTransforms(
      movePhase: _movePhase,
      periodD: strideDuration(_moving),
      idleSeconds: _idleSeconds,
      moving: _moving,
    );

    canvas.save();
    // Nhảy lên rồi về khi lên cấp (chỉ hình).
    if (_jumpFor > 0) {
      final lift =
          AnimSpec.levelUpJump *
          sin(pi * (1 - _jumpFor / AnimSpec.levelUpJumpTime));
      canvas.translate(0, -lift);
    }
    // Giật lùi khi trúng đòn (chỉ hình), lớn nhất lúc vừa trúng rồi về chỗ.
    if (_hitFor > 0) {
      final k = AnimSpec.hitKnockback * _hitFor / AnimSpec.hitFlash;
      canvas.translate(_hitDir.x * k, _hitDir.y * k);
    }
    // Phình nhẹ quanh tâm ô khi vừa nhặt ngọc.
    if (_bulgeFor > 0) {
      final s =
          1 +
          (AnimSpec.playerBulge - 1) * (_bulgeFor / AnimSpec.playerBulgeTime);
      canvas
        ..translate(_cellCenter, _cellCenter)
        ..scale(s)
        ..translate(-_cellCenter, -_cellCenter);
    }
    // Lật ngang quanh tâm ô để quay mặt theo hướng chạy. Vũ khí vẽ ở component
    // riêng nên không lật theo.
    if (_facingLeft) {
      canvas
        ..translate(_cellCenter * 2, 0)
        ..scale(-1, 1);
    }

    _drawShadow(canvas, vbToCell);
    if (_moving > 0.02) _drawDust(canvas, vbToCell);

    for (var i = 0; i < layers.length; i++) {
      final m = layerDrawMatrix(
        layers[i],
        joints,
        viewBoxToCell: vbToCell,
        imageToViewBox: imgToVb,
      );
      canvas
        ..save()
        ..transform(m.toMatrix4Storage());
      canvas.drawImage(images[i], Offset.zero, _layerPaint);
      canvas.restore();
    }

    // Phủ trắng lên đúng phần đục của từng lớp khi vừa trúng đòn.
    if (_hitFor > 0) {
      _flashPaint.colorFilter = ColorFilter.mode(
        Color.fromARGB(
          (220 * _hitFor / AnimSpec.hitFlash).round(),
          255,
          255,
          255,
        ),
        BlendMode.srcATop,
      );
      for (var i = 0; i < layers.length; i++) {
        final m = layerDrawMatrix(
          layers[i],
          joints,
          viewBoxToCell: vbToCell,
          imageToViewBox: imgToVb,
        );
        canvas
          ..save()
          ..transform(m.toMatrix4Storage());
        canvas.drawImage(images[i], Offset.zero, _flashPaint);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// Bóng elip dưới chân, co giãn nhẹ theo nhịp bước.
  void _drawShadow(Canvas canvas, Affine2D vbToCell) {
    final squash = 1 - (1 - AnimSpec.shadowSquash) * _bounce() * _moving;
    final (cx, cy) = vbToCell.apply(0, AnimSpec.dustOriginY + 16);
    _shadowPaint.color = Color.fromARGB(
      (0xFF * AnimSpec.shadowAlpha).round(),
      0,
      0,
      0,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: AnimSpec.shadowWidth * vbToCell.a * squash,
        height: AnimSpec.shadowHeight * vbToCell.d,
      ),
      _shadowPaint,
    );
  }

  /// Bụi tung lên khi đi và chạy: vài hạt lệch pha nhau, phóng to rồi mờ dần.
  void _drawDust(Canvas canvas, Affine2D vbToCell) {
    for (var i = 0; i < AnimSpec.dustCount; i++) {
      final p = (_movePhase + i / AnimSpec.dustCount) % 1;
      final vx = AnimSpec.dustOriginX + AnimSpec.dustToX * p;
      final vy = AnimSpec.dustOriginY + AnimSpec.dustToY * p;
      final (cx, cy) = vbToCell.apply(vx, vy);
      final scale =
          AnimSpec.dustScaleStart +
          (AnimSpec.dustScaleEnd - AnimSpec.dustScaleStart) * p;
      final alpha = AnimSpec.dustAlphaStart * (1 - p) * _moving;
      _dustPaint.color = Color.fromARGB(
        (0xFF * alpha).clamp(0, 255).round(),
        0xC9,
        0xB8,
        0x8A,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        AnimSpec.dustRadius * vbToCell.a * scale,
        _dustPaint,
      );
    }
  }

  /// Độ nảy của bước chân, 0 khi chạm đất, 1 ở đỉnh — chỉ để nhún bóng.
  double _bounce() => sin((_movePhase * 2 % 1) * pi).abs();
}
