import 'balance.dart';
import 'entities/combat_stats.dart';
import 'entities/stat_type.dart';

/// Nhịp tự hồi máu trong đợt.
class Regeneration {
  double _elapsed = 0;
  double _characterElapsed = 0;

  void reset() => _elapsed = _characterElapsed = 0;

  /// Trả về số máu hồi được trong frame này.
  int update(double dt, CombatStats stats, {double? healEverySeconds}) {
    var healed = 0;
    _elapsed += dt;
    if (_elapsed >= Balance.regenSeconds) {
      _elapsed -= Balance.regenSeconds;
      healed += stats[StatType.regen].round();
    }
    if (healEverySeconds != null) {
      _characterElapsed += dt;
      if (_characterElapsed >= healEverySeconds) {
        _characterElapsed -= healEverySeconds;
        healed++;
      }
    }
    return healed;
  }
}
