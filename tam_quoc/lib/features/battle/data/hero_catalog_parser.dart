import 'dart:convert';

import '../../../core/entities/hero_traits.dart';
import '../domain/entities/hero_profile.dart';
import '../domain/entities/skill.dart';

/// Đọc `assets/data/heroes.json`. Đây là dữ liệu đi kèm app nên sai là lỗi của
/// bản dựng: ném lỗi ngay, không lấy giá trị thay thế.
abstract final class HeroCatalogParser {
  static Map<String, HeroProfile> parse(String source) => {
    for (final row in jsonDecode(source) as List<Object?>)
      if (_hero(row! as Map<String, Object?>) case final hero) hero.id: hero,
  };

  static HeroProfile _hero(Map<String, Object?> json) => HeroProfile(
    id: json['id']! as String,
    name: json['name']! as String,
    faction: Faction.values.byName(json['faction']! as String),
    rarity: Rarity.values.byName(json['rarity']! as String),
    role: HeroRole.values.byName(json['role']! as String),
    basicTarget: TargetRule.values.byName(json['basicTarget']! as String),
    basicText: json['basicText']! as String,
    ultimate: _skill(json['ultimate']! as Map<String, Object?>),
    passives: [
      for (final passive in json['passives']! as List<Object?>)
        _passive(passive! as Map<String, Object?>),
    ],
  );

  static Skill _skill(Map<String, Object?> json) => Skill(
    name: json['name']! as String,
    text: json['text']! as String,
    target: switch (json['target']) {
      final String name => TargetRule.values.byName(name),
      _ => null,
    },
    power: json.number('power'),
    execute: json.number('execute'),
    lifesteal: json.number('lifesteal'),
    pierce: json.number('pierce'),
    stunChance: json.number('stunChance'),
    burn: json.number('burn'),
    attackDown: json.number('attackDown'),
    defenseDown: json.number('defenseDown'),
    rageDrain: json.number('rageDrain'),
    shield: json.number('shield'),
    allies: json['allies'] as int?,
    heal: json.number('heal'),
    rage: json.number('rage'),
    attackUp: json.number('attackUp'),
    defenseUp: json.number('defenseUp'),
    cleanse: json['cleanse'] != null,
  );

  static Passive _passive(Map<String, Object?> json) {
    final start = json.group('onStart');
    final turn = json.group('onTurn');
    final hurt = json.group('onHurt');
    final half = json.group('onHalfHealth');
    final kill = json.group('onKill');
    return Passive(
      name: json['name']! as String,
      text: json['text']! as String,
      health: json.number('health'),
      attack: json.number('attack'),
      defense: json.number('defense'),
      speed: json.number('speed'),
      critical: json.number('critical'),
      dodge: json.number('dodge'),
      resist: json.number('resist'),
      lifesteal: json.number('lifesteal'),
      pierce: json.number('pierce'),
      startRage: json.number('startRage'),
      teamAttack: json.number('teamAttack'),
      teamHealth: json.number('teamHealth'),
      teamDefense: json.number('teamDefense'),
      teamSpeed: json.number('teamSpeed'),
      teamStartRage: json.number('teamStartRage'),
      factionAttack: json.number('factionAttack'),
      factionHealth: json.number('factionHealth'),
      onStart: start == null
          ? null
          : (
              teamShield: start.number('teamShield'),
              shield: start.number('shield'),
              attackDown: start.number('attackDown'),
              defenseDown: start.number('defenseDown'),
            ),
      onTurn: turn == null
          ? null
          : (heal: turn.number('heal'), teamHeal: turn.number('teamHeal')),
      onHurt: hurt == null
          ? null
          : (rage: hurt.number('rage'), reflect: hurt.number('reflect')),
      onHalfHealth: half == null
          ? null
          : (
              attack: half.number('attack'),
              resist: half.number('resist'),
              shield: half.number('shield'),
              heal: half.number('heal'),
            ),
      onKill: kill == null
          ? null
          : (
              rage: kill.number('rage'),
              attack: kill.number('attack'),
              heal: kill.number('heal'),
            ),
    );
  }
}

extension on Map<String, Object?> {
  double number(String key) => (this[key] as num? ?? 0).toDouble();

  Map<String, Object?>? group(String key) => this[key] as Map<String, Object?>?;
}
