import 'dart:convert';

import '../../../core/entities/hero_traits.dart';
import '../domain/entities/hero_profile.dart';
import '../domain/entities/skill.dart';
import '../domain/services/passive_parser.dart';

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
        PassiveParser.parse(passive! as Map<String, Object?>),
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
}

extension on Map<String, Object?> {
  double number(String key) => (this[key] as num? ?? 0).toDouble();
}
