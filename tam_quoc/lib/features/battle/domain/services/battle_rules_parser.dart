import '../../../../core/entities/hero_traits.dart';
import '../entities/battle_rules.dart';
import '../entities/skill.dart';
import 'passive_parser.dart';

/// Đọc luật riêng của trận từ dữ liệu đi kèm app. Tên khóa lạ là lỗi bản dựng.
abstract final class BattleRulesParser {
  static BattleRules parse(Map<String, Object?> json) {
    _check(json, {
      'maxRounds',
      'winAtLimit',
      'allSurvive',
      'ally',
      'enemy',
      'boss',
    });
    return BattleRules(
      maxRounds: json['maxRounds'] as int? ?? 20,
      isWinAtLimit: json['winAtLimit'] == true,
      mustAllSurvive: json['allSurvive'] == true,
      ally: side(json['ally'] as Map<String, Object?>?),
      enemy: side(json['enemy'] as Map<String, Object?>?),
      boss: _boss(json['boss'] as Map<String, Object?>?),
    );
  }

  static SideRules side(Map<String, Object?>? json) {
    if (json == null) return SideRules.none;
    _check(json, {
      'healing',
      'startRage',
      'roundRage',
      'roundHealing',
      'strikes',
      'passives',
    });
    return SideRules(
      healing: json.number('healing'),
      startRage: json.number('startRage'),
      roundRage: json.number('roundRage'),
      roundHealing: json.number('roundHealing'),
      strikes: [
        for (final row in json['strikes'] as List<Object?>? ?? const [])
          _strike(row! as Map<String, Object?>),
      ],
      passives: [
        for (final row in json['passives'] as List<Object?>? ?? const [])
          (
            _filter((row! as Map<String, Object?>)['who']),
            PassiveParser.parse(row as Map<String, Object?>),
          ),
      ],
    );
  }

  static StrikeRule _strike(Map<String, Object?> json) {
    _check(json, {'from', 'to', 'kind', 'percent', 'burn', 'stun'});
    return StrikeRule(
      attacker: _filter(json['from']),
      target: _filter(json['to']),
      kind: StrikeKind.values.byName(json['kind'] as String? ?? 'any'),
      percent: json.number('percent'),
      burn: json.number('burn'),
      stunChance: json.number('stun'),
    );
  }

  static UnitFilter _filter(Object? raw) {
    if (raw == null) return UnitFilter.everyone;
    final json = raw as Map<String, Object?>;
    _check(json, {'roles', 'factions', 'column'});
    return UnitFilter(
      roles: {
        for (final name in json['roles'] as List<Object?>? ?? const [])
          HeroRole.values.byName(name! as String),
      },
      factions: {
        for (final name in json['factions'] as List<Object?>? ?? const [])
          Faction.values.byName(name! as String),
      },
      column: json['column'] as int?,
    );
  }

  static BossRules? _boss(Map<String, Object?>? json) {
    if (json == null) return null;
    _check(json, {
      'cannotFall',
      'basicTarget',
      'ultimateTarget',
      'basicPower',
      'shieldEvery',
      'shieldPower',
      'brokenBonus',
      'enrageRound',
      'enrageAttack',
      'burnedHealing',
      'intactFrontBonus',
      'basicMark',
      'maxMark',
      'minionsEvery',
    });
    TargetRule? target(String key) => switch (json[key]) {
      final String name => TargetRule.values.byName(name),
      _ => null,
    };
    return BossRules(
      cannotFall: json['cannotFall'] == true,
      basicTarget: target('basicTarget'),
      ultimateTarget: target('ultimateTarget'),
      basicPower: (json['basicPower'] as num? ?? 100).toDouble(),
      shieldEvery: json['shieldEvery'] as int? ?? 0,
      shieldPower: json.number('shieldPower'),
      brokenBonus: json.number('brokenBonus'),
      enrageRound: json['enrageRound'] as int? ?? 0,
      enrageAttack: json.number('enrageAttack'),
      burnedHealing: json.number('burnedHealing'),
      intactFrontBonus: json.number('intactFrontBonus'),
      basicMark: json.number('basicMark'),
      maxMark: json.number('maxMark'),
      minionsEvery: json['minionsEvery'] as int? ?? 0,
    );
  }

  static void _check(Map<String, Object?> json, Set<String> known) {
    final unknown = json.keys.toSet().difference(known);
    if (unknown.isNotEmpty) throw FormatException('Unknown rule: $unknown');
  }
}

extension on Map<String, Object?> {
  double number(String key) => (this[key] as num? ?? 0).toDouble();
}
