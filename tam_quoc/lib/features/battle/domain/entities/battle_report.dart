import 'battle_event.dart';
import 'battle_member.dart';

/// Một tướng trong trận: ai, bên nào, vào trận với bao nhiêu máu và nộ. Vị trí
/// trong [BattleReport.units] là số hiệu mà các sự kiện dùng.
class BattleUnit {
  const BattleUnit({
    required this.member,
    required this.isEnemy,
    required this.initial,
    required this.last,
    this.isBoss = false,
  });

  final BattleMember member;
  final bool isEnemy;
  final Vitals initial;
  final Vitals last;

  /// Trùm có luật riêng, vẽ to hơn.
  final bool isBoss;
}

class BattleReport {
  const BattleReport({
    required this.units,
    required this.events,
    required this.isWin,
    required this.rounds,
    this.maxRounds = 20,
  });

  final List<BattleUnit> units;
  final List<BattleEvent> events;
  final bool isWin;
  final int rounds;
  final int maxRounds;
}
