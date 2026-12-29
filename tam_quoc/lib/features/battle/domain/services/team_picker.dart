import 'dart:math';

import '../entities/battle_member.dart';
import '../entities/hero_profile.dart';
import '../entities/lineup.dart';
import 'battle_engine.dart';
import 'hero_growth.dart';

/// Chọn năm tướng đánh tốt nhất bằng cách đánh thử. Năm người lực chiến cao
/// nhất thường toàn tướng Thủ: khó chết nhưng cũng không hạ được ai.
class TeamPicker {
  const TeamPicker({
    required this.shape,
    required this.memberAt,
    required this.rivals,
    this.toughness = 1.15,
  });

  /// Chỉ xét chừng này tướng lực chiến cao nhất, để bấm là có ngay.
  static const poolSize = 12;
  static const _seeds = [11, 12, 13];

  final FormationShape shape;
  final BattleMember Function(HeroProfile hero, int slot) memberAt;

  /// Các đội địch sắp gặp. Khi thử, chúng được đưa về ngang cấp với đội mình:
  /// thử với địch quá yếu hay quá mạnh thì đội nào cũng như nhau.
  final List<List<BattleMember>> rivals;

  /// Địch lúc thử mạnh hơn đội mình bao nhiêu lần.
  final double toughness;

  /// [ranked] xếp từ lực chiến cao xuống thấp.
  Lineup pick(List<HeroProfile> ranked) {
    final pool = ranked.take(poolSize).toList();
    var team = pool.take(Lineup.maxHeroes).toList();
    if (pool.length <= Lineup.maxHeroes || rivals.isEmpty) {
      return Lineup(shape: shape).fill(team);
    }
    final tests = _matchedTo(_membersOf(team));
    var best = _score(team, tests);
    // Mỗi vòng thay một người, chọn cách thay lợi nhất, tới khi hết cách.
    for (List<HeroProfile>? next = team; next != null;) {
      team = next;
      next = null;
      for (final hero in pool.where((hero) => !team.contains(hero))) {
        for (var i = 0; i < team.length; i++) {
          final trial = [...team]..[i] = hero;
          final score = _score(trial, tests);
          if (score <= best) continue;
          best = score;
          next = trial;
        }
      }
    }
    return Lineup(shape: shape).fill(team);
  }

  List<BattleMember> _membersOf(List<HeroProfile> team) {
    final heroes = {for (final hero in team) hero.id: hero};
    return [
      for (final MapEntry(key: slot, value: id) in Lineup(
        shape: shape,
      ).fill(team).slots.entries)
        memberAt(heroes[id]!, slot),
    ];
  }

  List<List<BattleMember>> _matchedTo(List<BattleMember> team) {
    final level = (team.fold(0, (sum, m) => sum + m.level) / team.length)
        .round();
    BattleMember copy(BattleMember rival, double scale) => BattleMember(
      hero: rival.hero,
      slot: rival.slot,
      level: level,
      scale: scale,
      extraPassives: rival.extraPassives,
    );
    final target = _powerOf(team) * toughness;
    return [
      for (final rival in rivals)
        () {
          final even = [for (final member in rival) copy(member, member.scale)];
          final factor = target / _powerOf(even);
          return [
            for (final member in even) copy(member, member.scale * factor),
          ];
        }(),
    ];
  }

  static double _powerOf(List<BattleMember> team) => team.fold(
    0,
    (sum, member) => sum + HeroGrowth.statsOf(member).power * member.scale,
  );

  /// Trận thắng được 1 điểm; phần máu còn lại phân hơn thua giữa các đội cùng
  /// số trận thắng.
  double _score(List<HeroProfile> team, List<List<BattleMember>> tests) {
    final members = _membersOf(team);
    var score = 0.0;
    for (final enemies in tests) {
      for (final seed in _seeds) {
        final report = BattleEngine.run(
          allies: members,
          enemies: enemies,
          seed: seed,
        );
        var ours = 0.0, theirs = 0.0;
        for (final unit in report.units) {
          final left = max(0, unit.last.health) / unit.last.maxHealth;
          unit.isEnemy ? theirs += left : ours += left;
        }
        score +=
            (report.isWin ? 1 : 0) +
            (ours / members.length - theirs / enemies.length) / 2;
      }
    }
    return score;
  }
}
