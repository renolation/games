import '../entities/battle_event.dart';
import '../entities/battle_report.dart';

/// Số liệu tổng kết đọc từ diễn biến trận.
abstract final class BattleStats {
  /// Sát thương một tướng phải nhận, trừ đi phần máu tướng đó hồi lại.
  static int netDamageTo(BattleReport report, int unit) {
    var total = 0.0;
    for (final event in report.events) {
      switch (event) {
        case DamageDealt(:final target, :final amount) when target == unit:
          total += amount;
        case Healed(:final target, :final amount) when target == unit:
          total -= amount;
        default:
          break;
      }
    }
    return total <= 0 ? 0 : total.round();
  }

  /// Sát thương mỗi tướng gây ra bằng đòn của mình, theo số hiệu tướng.
  static Map<int, double> damageDealt(BattleReport report) {
    final totals = <int, double>{};
    int? actor;
    for (final event in report.events) {
      switch (event) {
        case RoundStarted() || TurnStarted():
          actor = null;
        case ActionStarted():
          actor = event.actor;
        case DamageDealt(source: DamageSource.hit) when actor != null:
          totals[actor] = (totals[actor] ?? 0) + event.amount;
        default:
          break;
      }
    }
    return totals;
  }

  /// Phần máu đội địch còn lại khi trận kết thúc, từ 0 tới 1.
  static double enemyHealthLeft(BattleReport report) {
    var left = 0.0, full = 0.0;
    for (final unit in report.units.where((unit) => unit.isEnemy)) {
      left += unit.last.health;
      full += unit.last.maxHealth;
    }
    return full == 0 ? 0 : (left / full).clamp(0, 1);
  }
}
