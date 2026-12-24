import 'balance.dart';

/// Việc trùm vừa làm trong một frame.
typedef BossActions = ({bool shoots, bool aims, bool slams});

/// Nhịp ra đòn của trùm: bắn tỏa tròn và nhảy dậm chạy riêng, không chờ nhau.
class BossPattern {
  double _untilShot = Balance.bossShotInterval;
  double _untilJump = Balance.bossJumpInterval;
  double? _aimLeft;

  /// Phần thời gian báo trước đã trôi qua, từ 0 tới 1; null khi không nhảy.
  double? get aimProgress => switch (_aimLeft) {
    final left? => 1 - left / Balance.bossJumpWarning,
    null => null,
  };

  void reset() {
    _untilShot = Balance.bossShotInterval;
    _untilJump = Balance.bossJumpInterval;
    _aimLeft = null;
  }

  /// Bỏ cú nhảy đang báo trước; lần nhảy kế tiếp vẫn đúng nhịp.
  void cancelJump() => _aimLeft = null;

  /// `aims` đúng ở frame bắt đầu báo trước, `slams` ở frame dậm xuống.
  BossActions update(double dt) {
    _untilShot -= dt;
    final shoots = _untilShot <= 0;
    if (shoots) _untilShot += Balance.bossShotInterval;

    var slams = false;
    if (_aimLeft case final left?) {
      slams = left <= dt;
      _aimLeft = slams ? null : left - dt;
    }
    _untilJump -= dt;
    final aims = _untilJump <= 0;
    if (aims) {
      _untilJump += Balance.bossJumpInterval;
      _aimLeft = Balance.bossJumpWarning;
    }
    return (shoots: shoots, aims: aims, slams: slams);
  }
}
