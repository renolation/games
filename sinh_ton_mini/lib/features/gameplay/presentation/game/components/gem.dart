import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../domain/balance.dart';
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

  /// Đã lọt vào vùng hút thì bay tới cùng, kể cả khi người chơi chạy xa.
  bool _isAttracted = false;

  /// Thời gian còn lại của cú bật nhẹ khi vừa rơi (chỉ để vẽ).
  double _pop = 0;

  void drop(Vector2 at, int value) {
    this.value = value;
    position.setFrom(at);
    // Viên giá trị cao to hơn để người chơi nhận ra.
    scale.setAll(value > 1 ? 1.5 : 1);
    _isAttracted = false;
    _pop = Balance.gemPopDuration;
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame bỏ qua lệnh gỡ một component dùng lại mà chưa kịp gắn vào sân, nên
    // phải gỡ lại ở đây.
    if (!game.gems.contains(this)) return removeFromParent();
    _pop = max(0, _pop - dt);
    _step
      ..setFrom(game.player.position)
      ..sub(position);
    final distance = _step.length;
    _isAttracted = _isAttracted || distance <= game.stats.magnetRadius;
    if (!_isAttracted) return;
    final travel = Balance.gemSpeed * dt;
    if (distance - travel <= Balance.playerRadius) return game.collectGem(this);
    position.addScaled(_step, min(1, travel / distance));
  }

  @override
  void render(Canvas canvas) {
    if (!game.gemBlinkVisible) return;
    if (_pop <= 0) return canvas.drawPath(_path, _paint);
    // Bật to rồi co về kích cỡ thật, neo tại tâm viên ngọc (6, 7).
    final overshoot = 1 + 0.6 * (_pop / Balance.gemPopDuration);
    canvas
      ..save()
      ..translate(6, 7)
      ..scale(overshoot)
      ..translate(-6, -7)
      ..drawPath(_path, _paint)
      ..restore();
  }
}
