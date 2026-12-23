import 'balance.dart';

/// Nhịp bắn của một con quái: chờ, lấy đà, bắn. Đạn và vị trí do nơi gọi lo.
class EnemyAttackClock {
  double _untilWindUp = 0;
  double _windUpLeft = 0;
  bool _isWindingUp = false;

  bool get isWindingUp => _isWindingUp;

  /// [firstDelay] nên ngẫu nhiên, để quái sinh gần nhau không bắn đồng loạt.
  void reset({required double firstDelay}) {
    _untilWindUp = firstDelay;
    _isWindingUp = false;
  }

  /// Trả về true ở đúng frame cần bắn. [interval] tính từ phát này tới phát
  /// sau. Hết đà mà [canFire] không còn đúng thì bỏ phát đó và chờ lại.
  bool update(double dt, {required double interval, required bool canFire}) {
    if (_isWindingUp) {
      _windUpLeft -= dt;
      if (_windUpLeft > 0) return false;
      _isWindingUp = false;
      if (!canFire) return false;
      _untilWindUp = interval - Balance.enemyWindUp;
      return true;
    }
    _untilWindUp -= dt;
    if (_untilWindUp <= 0 && canFire) {
      _isWindingUp = true;
      _windUpLeft = Balance.enemyWindUp;
    }
    return false;
  }
}
