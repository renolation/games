import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/data/hero_catalog_parser.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_event.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_rules.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_stats.dart';
import 'package:tam_quoc/features/battle/domain/entities/skill.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_rules_parser.dart';

void main() {
  final heroes = HeroCatalogParser.parse(
    File('assets/data/heroes.json').readAsStringSync(),
  );
  BattleMember member(String id, int slot, {int health = 0, int level = 1}) =>
      BattleMember(
        hero: heroes[id]!,
        slot: slot,
        level: level,
        gear: HeroStats(health: health, attack: 0, defense: 0, speed: 0),
      );
  final allies = [
    member('hoang_trung', 5),
    member('giao_uy', 1, health: 4000),
    member('quach_gia', 7),
  ];
  final enemies = [member('hua_chu', 5, health: 90000)];

  BattleReport run(BattleRules rules, {List<BattleMember>? against}) =>
      BattleEngine.run(
        allies: allies,
        enemies: against ?? enemies,
        seed: 5,
        rules: rules,
      );
  Iterable<T> eventsOf<T>(BattleReport report) => report.events.whereType<T>();
  double damageOn(BattleReport report, int unit) =>
      eventsOf<DamageDealt>(report)
          .where((it) => it.target == unit)
          .fold(0, (sum, it) => sum + it.amount);
  final foe = allies.length;

  test('bộ luật trống thì trận không đổi một sự kiện nào', () {
    final plain = BattleEngine.run(allies: allies, enemies: enemies, seed: 5);
    final empty = run(BattleRulesParser.parse(const {}));
    expect(empty.events.length, plain.events.length);
    expect(damageOn(empty, foe), damageOn(plain, foe));
  });

  test('giới hạn vòng, hết vòng vẫn thắng', () {
    final report = run(const BattleRules(maxRounds: 4, isWinAtLimit: true));
    expect((report.rounds, report.isWin, report.maxRounds), (4, true, 4));
    expect(run(const BattleRules(maxRounds: 4)).isWin, isFalse);
  });

  test('trùm không gục dù máu cạn', () {
    final report = run(
      const BattleRules(
        maxRounds: 10,
        isWinAtLimit: true,
        boss: BossRules(cannotFall: true),
      ),
      against: [member('hua_chu', 5)],
    );
    expect(report.rounds, 10);
    expect(report.units[foe].last.health, greaterThan(0));
    expect(report.units[foe].isBoss, isTrue);
    expect(
      damageOn(report, foe),
      greaterThan(report.units[foe].last.maxHealth),
    );
  });

  test('người mở màn đủ nộ, máu còn lại và nộ đầu trận theo luật', () {
    final report = run(
      const BattleRules(
        ally: SideRules(openerSlot: 5, startRage: -20, healthRatios: {1: 0.25}),
      ),
    );
    final [archer, guard, _] = report.units.take(3).toList();
    expect(archer.initial.rage, 100);
    expect(guard.initial.rage, 30);
    expect(guard.initial.healthRatio, closeTo(0.25, 0.001));
  });

  test('đòn theo vai mạnh lên hoặc yếu đi', () {
    double withRule(double percent) => damageOn(
      run(
        BattleRules(
          maxRounds: 3,
          ally: SideRules(
            strikes: [
              StrikeRule(
                attacker: const UnitFilter(roles: {HeroRole.attacker}),
                percent: percent,
              ),
            ],
          ),
        ),
      ),
      foe,
    );
    expect(withRule(50), greaterThan(withRule(0)));
    expect(withRule(-50), lessThan(withRule(0)));
  });

  test('khiên dựng định kỳ, vỡ thì báo và nhận thêm đòn', () {
    final report = run(
      const BattleRules(
        maxRounds: 9,
        boss: BossRules(shieldEvery: 3, shieldPower: 50, brokenBonus: 100),
      ),
    );
    final notices = eventsOf<RuleTriggered>(report).map((it) => it.notice);
    expect(notices.where((it) => it == BattleNotice.shield), hasLength(3));
    expect(notices, contains(BattleNotice.broken));
  });

  test('dọn hết lính thì trùm choáng, lính đứng dậy sau ba vòng', () {
    final report = run(
      const BattleRules(
        maxRounds: 9,
        boss: BossRules(cannotFall: true, minionsEvery: 3),
      ),
      against: [
        member('hua_chu', 5, health: 90000),
        for (final slot in const [1, 4])
          BattleMember(hero: heroes['giao_binh']!, slot: slot, scale: 0.1),
      ],
    );
    expect(
      eventsOf<StatusApplied>(report)
          .any((it) => it.target == foe && it.status == BattleStatus.stunned),
      isTrue,
    );
    expect(eventsOf<UnitRevived>(report), isNotEmpty);
    // Trận chưa xong khi lính gục hết mà trùm còn.
    expect(report.rounds, 9);
  });

  test('trừ nộ mỗi vòng thì ít ultimate hơn', () {
    int ultimates(double drain) => eventsOf<ActionStarted>(
      run(BattleRules(ally: SideRules(roundRage: drain), maxRounds: 10)),
    ).where((it) => it.isUltimate && it.actor < foe).length;
    expect(ultimates(-20), lessThan(ultimates(0)));
  });

  test('trùm chọn mục tiêu theo luật', () {
    final report = run(
      const BattleRules(
        maxRounds: 2,
        boss: BossRules(basicTarget: TargetRule.all),
      ),
    );
    final action = eventsOf<ActionStarted>(report)
        .firstWhere((it) => it.actor == foe && !it.isUltimate);
    expect(action.targets, hasLength(3));
  });

  test('có người gục là thua khi luật đòi giữ đủ người', () {
    final report = BattleEngine.run(
      allies: [
        member('giao_binh', 1),
        member('quan_vu', 5, level: 60),
        member('lu_bo', 4, level: 60),
      ],
      enemies: [member('hua_chu', 2, level: 40, health: 200000)],
      seed: 3,
      rules: const BattleRules(mustAllSurvive: true),
    );
    expect(report.isWin, isFalse);
    expect(eventsOf<UnitDefeated>(report), hasLength(1));
  });

  test('tên luật lạ trong dữ liệu là lỗi', () {
    expect(
      () => BattleRulesParser.parse(const {'maxRound': 3}),
      throwsFormatException,
    );
  });
}
