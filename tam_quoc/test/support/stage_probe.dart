import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/battle/presentation/game/battle_director.dart';

/// Đánh thử [battles] trận với địch đã nhân sức [scale]: tỉ lệ thắng, máu địch
/// còn lại ở trận thua đứng giữa, số giây trung bình. `rhythm.js` đọc các khóa.
Map<String, Object> probeStage({
  required List<BattleMember> allies,
  required List<BattleMember> enemies,
  required double scale,
  required int battles,
}) {
  var wins = 0;
  var seconds = 0.0;
  final left = <double>[];
  for (var seed = 1; seed <= battles; seed++) {
    final report = BattleEngine.run(
      allies: allies,
      enemies: enemies,
      seed: seed * 7919,
    );
    seconds += BattleDirector.secondsOf(report);
    if (report.isWin) {
      wins++;
    } else {
      left.add(report.enemyHealthLeft);
    }
  }
  left.sort();
  return {
    'x': scale,
    'win': wins / battles,
    'left': left.isEmpty ? 0 : left[left.length ~/ 2],
    'sec': seconds / battles,
  };
}

extension on BattleReport {
  double get enemyHealthLeft {
    var left = 0.0;
    var full = 0.0;
    for (final unit in units) {
      if (!unit.isEnemy) continue;
      left += unit.last.health;
      full += unit.initial.maxHealth;
    }
    return left / full;
  }
}
