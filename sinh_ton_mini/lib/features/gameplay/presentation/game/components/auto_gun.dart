import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../survival_game.dart';
import 'enemy.dart';

/// Tự bắn địch gần nhất trong tầm. Không có mục tiêu thì giữ sẵn phát bắn.
class AutoGun extends Component with HasGameReference<SurvivalGame> {
  double interval = Balance.fireInterval;
  double _cooldown = 0;

  void reset() => _cooldown = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _cooldown -= dt;
    if (_cooldown > 0) return;
    final target = _nearestInRange();
    if (target == null) {
      _cooldown = 0;
      return;
    }
    game.fireAt(target);
    // Cộng dồn phần lẻ của frame để nhịp bắn không phụ thuộc số khung hình.
    _cooldown += interval;
  }

  Enemy? _nearestInRange() {
    final from = game.player.position;
    Enemy? nearest;
    var best = Balance.fireRange * Balance.fireRange;
    for (final enemy in game.enemies) {
      final distance = enemy.position.distanceToSquared(from);
      if (distance <= best) {
        best = distance;
        nearest = enemy;
      }
    }
    return nearest;
  }
}
