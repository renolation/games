/// Diễn biến của trận theo đúng thứ tự xảy ra. Màn trận chỉ diễn lại danh sách
/// này, không tự tính gì thêm.
sealed class BattleEvent {
  const BattleEvent();
}

class RoundStarted extends BattleEvent {
  const RoundStarted(this.round);

  final int round;
}

/// Tới lượt một tướng. Mọi sự kiện sau nó, tới [TurnStarted] hoặc
/// [RoundStarted] kế tiếp, xảy ra trong lượt này.
class TurnStarted extends BattleEvent {
  const TurnStarted(this.unit);

  final int unit;
}

/// Tung đòn. Các sự kiện còn lại của lượt là hệ quả của đòn này.
class ActionStarted extends BattleEvent {
  const ActionStarted(
    this.actor, {
    required this.isUltimate,
    required this.targets,
  });

  final int actor;
  final bool isUltimate;

  /// Các tướng địch bị nhắm tới; rỗng khi chiêu chỉ hỗ trợ đồng đội.
  final List<int> targets;
}

enum DamageSource { hit, reflect, burn }

class DamageDealt extends BattleEvent {
  const DamageDealt(
    this.target,
    this.amount, {
    this.source = DamageSource.hit,
    this.isCritical = false,
  });

  final int target;
  final double amount;
  final DamageSource source;
  final bool isCritical;
}

class AttackDodged extends BattleEvent {
  const AttackDodged(this.target);

  final int target;
}

class Healed extends BattleEvent {
  const Healed(this.target, this.amount);

  final int target;
  final double amount;
}

enum BattleStatus {
  stunned,
  burning,
  attackUp,
  attackDown,
  defenseUp,
  defenseDown,
}

class StatusApplied extends BattleEvent {
  const StatusApplied(this.target, this.status);

  final int target;
  final BattleStatus status;
}

/// Lượt bị mất vì choáng.
class TurnSkipped extends BattleEvent {
  const TurnSkipped(this.unit);

  final int unit;
}

/// Máu, khiên và nộ của một tướng sau khi thay đổi.
class VitalsChanged extends BattleEvent {
  const VitalsChanged(this.unit, this.vitals);

  final int unit;
  final Vitals vitals;
}

/// Lính của trùm đứng dậy trở lại.
class UnitRevived extends BattleEvent {
  const UnitRevived(this.unit);

  final int unit;
}

enum BattleNotice { shield, broken, enraged }

/// Luật riêng của trận vừa có tác dụng lên một tướng.
class RuleTriggered extends BattleEvent {
  const RuleTriggered(this.unit, this.notice);

  final int unit;
  final BattleNotice notice;
}

class UnitDefeated extends BattleEvent {
  const UnitDefeated(this.unit);

  final int unit;
}

class Vitals {
  const Vitals({
    required this.health,
    required this.maxHealth,
    required this.shield,
    required this.rage,
  });

  final double health;
  final double maxHealth;
  final double shield;
  final double rage;

  double get healthRatio => (health / maxHealth).clamp(0, 1);

  @override
  bool operator ==(Object other) =>
      other is Vitals &&
      other.health == health &&
      other.maxHealth == maxHealth &&
      other.shield == shield &&
      other.rage == rage;

  @override
  int get hashCode => Object.hash(health, maxHealth, shield, rage);
}
