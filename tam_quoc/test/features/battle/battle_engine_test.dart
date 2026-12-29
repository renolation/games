import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/data/hero_catalog_parser.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_event.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_profile.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_stats.dart';
import 'package:tam_quoc/features/battle/domain/entities/skill.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';

/// Hai nội tại của trùm trong `tool/build_battle_fixtures.js`.
const _bossPassives = [
  Passive(onHalfHealth: (attack: 30, resist: 0, shield: 0, heal: 25)),
  Passive(onStart: (teamShield: 15, shield: 0, attackDown: 0, defenseDown: 0)),
];

void main() {
  final heroes = HeroCatalogParser.parse(
    File('assets/data/heroes.json').readAsStringSync(),
  );
  final byName = {for (final hero in heroes.values) hero.name: hero};
  final samples = (jsonDecode(
    File('test/fixtures/battles.json').readAsStringSync(),
  ) as List<Object?>).cast<Map<String, Object?>>();

  BattleReport replay(Map<String, Object?> sample) => BattleEngine.run(
    allies: _team(sample['a']!, byName),
    enemies: _team(sample['b']!, byName),
    seed: sample['seed']! as int,
  );

  test('đủ 70 tướng', () => expect(heroes, hasLength(70)));

  test('khớp luat.js trên mọi trận mẫu: kết quả, số vòng, máu từng tướng', () {
    expect(samples.length, greaterThanOrEqualTo(200));
    for (final (index, sample) in samples.indexed) {
      final report = replay(sample);
      expect(
        (report.isWin, report.rounds),
        (sample['win'], sample['round']),
        reason: 'battle $index',
      );
      final health = (sample['hp']! as List<Object?>).cast<num>();
      for (final (unit, expected) in health.indexed) {
        expect(
          report.units[unit].last.health,
          closeTo(expected, 0.001),
          reason: 'battle $index unit $unit',
        );
      }
    }
  });

  test('diễn lại danh sách sự kiện thì ra đúng trạng thái cuối', () {
    for (final sample in samples) {
      final report = replay(sample);
      final vitals = [for (final unit in report.units) unit.initial];
      final defeated = <int>[];
      for (final event in report.events) {
        switch (event) {
          case VitalsChanged(:final unit, vitals: final next):
            vitals[unit] = next;
          case UnitDefeated(:final unit):
            defeated.add(unit);
          case _:
        }
      }
      expect(vitals, [for (final unit in report.units) unit.last]);
      expect(defeated.toSet(), hasLength(defeated.length));
      expect(defeated.toSet(), {
        for (final (index, unit) in report.units.indexed)
          if (unit.last.health <= 0) index,
      });
    }
  });

  test('cùng phe', () {
    int bonus(String counts) => BattleEngine.factionBonus([
      for (final (index, count) in counts.split('').indexed)
        for (var i = 0; i < int.parse(count); i++) Faction.values[index],
    ]);
    expect(bonus('5'), 25);
    expect(bonus('41'), 20);
    expect(bonus('32'), 15);
    expect(bonus('311'), 10);
    expect(bonus('221'), 0);
    expect(bonus('0'), 0);
  });
}

List<BattleMember> _team(Object json, Map<String, HeroProfile> heroes) => [
  for (final row in (json as List<Object?>).cast<Map<String, Object?>>())
    BattleMember(
      hero: heroes[row['n']]!,
      slot: row['o']! as int,
      level: row['L']! as int,
      stars: row['s']! as int,
      breakthrough: row['d'] as int?,
      gear: switch (row['do']) {
        final Map<String, Object?> gear => HeroStats(
          health: gear['mau']! as int,
          attack: gear['cong']! as int,
          defense: gear['thu']! as int,
          speed: gear['toc']! as int,
        ),
        _ => HeroStats.zero,
      },
      scale: (row['k'] as num? ?? 1).toDouble(),
      extraPassives: row['them'] == null ? const [] : _bossPassives,
    ),
];
