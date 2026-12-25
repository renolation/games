import 'dart:math';

import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../survival_game.dart';
import 'hazard.dart';

/// Chiêu quét lửa của Chằn Tinh: thả lần lượt các vùng lửa theo một cung, tạo
/// cảm giác lửa quét ngang sân. Tự kết thúc khi thả đủ số vùng.
class FireSweep extends Component with HasGameReference<SurvivalGame> {
  FireSweep(Vector2 origin, this._baseAngle) : _origin = origin.clone();

  final Vector2 _origin;
  final double _baseAngle;
  int _laid = 0;
  double _timer = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _timer -= dt;
    if (_timer <= 0 && _laid < Balance.fireSweepZones) {
      _lay();
      _laid++;
      _timer = Balance.fireSweepStep;
    }
    if (_laid >= Balance.fireSweepZones) game.endBossAttack(this);
  }

  void _lay() {
    const zones = Balance.fireSweepZones;
    final fraction = zones == 1 ? 0.5 : _laid / (zones - 1);
    final angle =
        _baseAngle - Balance.fireSweepArc / 2 + Balance.fireSweepArc * fraction;
    final at = Vector2(cos(angle), sin(angle))
      ..scale(Balance.fireSweepReach)
      ..add(_origin);
    const margin = 30.0;
    at.setValues(
      at.x.clamp(margin, Balance.arenaSize - margin),
      at.y.clamp(margin, Balance.arenaSize - margin),
    );
    game.spawnHazard(
      at,
      kind: HazardKind.fire,
      radius: Balance.fireSweepRadius,
      dps: Balance.fireSweepDamagePerSecond,
      duration: Balance.fireSweepDuration,
    );
  }
}
