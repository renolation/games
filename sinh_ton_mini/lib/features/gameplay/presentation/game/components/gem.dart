import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../domain/balance.dart';
import '../../../domain/rig/anim_spec.dart';
import '../survival_game.dart';

/// Ngọc rơi ra khi hạ địch. Lấy từ pool, nên mọi trạng thái phải được đặt lại
/// trong [drop].
class Gem extends PositionComponent with HasGameReference<SurvivalGame> {
  Gem() : super(size: Vector2(12, 14), anchor: Anchor.center);

  static final _paint = Paint()..color = AppColors.xp;
  static final _path = Path()
    ..addPolygon(const [
      Offset(6, 0),
      Offset(12, 7),
      Offset(6, 14),
      Offset(0, 7),
    ], true);

  final Vector2 _step = Vector2.zero();
  int value = 0;
  double _baseScale = 1;

  /// Đã lọt vào vùng hút thì bay tới cùng, kể cả khi người chơi chạy xa.
  bool _attracted = false;
  final Vector2 _recoilDir = Vector2.zero();
  double _startDist = 0; // quãng đường lúc vừa bị hút
  double _recoil = 0; // thời gian còn lại của cú bật ngược
  double _speed = 0; // tốc độ hút, tăng nhanh dần

  /// Cú nảy lên khi vừa rơi (chỉ để vẽ).
  double _bounce = 0;

  void drop(Vector2 at, int value) {
    this.value = value;
    position.setFrom(at);
    // Viên giá trị cao to hơn để người chơi nhận ra.
    _baseScale = value > 1 ? 1.5 : 1;
    scale.setAll(_baseScale);
    _attracted = false;
    _recoil = 0;
    _speed = 0;
    _startDist = 0;
    _bounce = AnimSpec.gemBounceTime;
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame bỏ qua lệnh gỡ một component dùng lại mà chưa kịp gắn vào sân, nên
    // phải gỡ lại ở đây.
    if (!game.gems.contains(this)) return removeFromParent();
    _bounce = max(0, _bounce - dt);
    _step
      ..setFrom(game.player.position)
      ..sub(position);
    final distance = _step.length;
    if (!_attracted && distance <= game.stats.magnetRadius) {
      _attracted = true;
      _recoil = AnimSpec.gemRecoilTime;
      _startDist = distance;
      _recoilDir
        ..setFrom(_step)
        ..scale(-1);
      if (_recoilDir.isZero()) _recoilDir.setValues(0, -1);
      _recoilDir.normalize();
    }
    if (!_attracted) return;
    if (_recoil > 0) {
      // Bật ngược 18% quãng đường trong gemRecoilTime rồi mới hút vào.
      final speed =
          AnimSpec.gemRecoilFraction * _startDist / AnimSpec.gemRecoilTime;
      position.addScaled(_recoilDir, speed * dt);
      _recoil -= dt;
      return;
    }
    // Hút nhanh dần về người chơi, nhỏ còn gemShrink khi tới nơi.
    _speed += AnimSpec.gemAccel * dt;
    final travel = _speed * dt;
    final denom = _startDist * (1 + AnimSpec.gemRecoilFraction);
    final progress = denom <= 0 ? 0.0 : (1 - distance / denom).clamp(0.0, 1.0);
    scale.setAll(lerpDouble(_baseScale, AnimSpec.gemShrink, progress)!);
    if (distance - travel <= Balance.playerRadius) return game.collectGem(this);
    position.addScaled(_step, min(1, travel / distance));
  }

  @override
  void render(Canvas canvas) {
    if (!game.gemBlinkVisible) return;
    if (_bounce <= 0) return canvas.drawPath(_path, _paint);
    // Nảy lên rồi rơi về chỗ.
    final lift =
        AnimSpec.gemBounce * sin(pi * (1 - _bounce / AnimSpec.gemBounceTime));
    canvas
      ..save()
      ..translate(0, -lift)
      ..drawPath(_path, _paint)
      ..restore();
  }
}
