import '../../../core/entities/hero_traits.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../../battle/domain/entities/stat_boost.dart';
import '../domain/entities/codex_rules.dart';

/// Các tướng đã nhận quà gặp lần đầu.
const codexSlice = SaveSlice<Set<String>>(
  'codex',
  decode: _decode,
  encode: _encode,
);

Set<String> _decode(Map<String, Object?> json) =>
    json.readList<String>('claimed').toSet();

Map<String, Object?> _encode(Set<String> claimed) => {
  'claimed': claimed.toList(),
};

CodexRules parseCodexRules(Map<String, Object?> json) {
  final gifts = json.readObject('gifts');
  final milestones = json.readObject('milestones');
  final stats = milestones.readObject('stats');
  return CodexRules(
    gifts: {
      for (final rarity in Rarity.values) rarity: gifts[rarity.name]! as int,
    },
    stories: json.readObject('stories').cast<String, String>(),
    bonds: [
      for (final raw in json['bonds']! as List<Object?>)
        _parseBond(raw! as Map<String, Object?>),
    ],
    bondPercents: json.readList<int>('bondPercents'),
    bondStars: json.readList<int>('bondStars'),
    milestones: milestones.readList<int>('counts'),
    milestonePercent: milestones['percent']! as int,
    factionStats: {
      for (final faction in Faction.values)
        faction: BoostStat.values.byName(stats[faction.name]! as String),
    },
    cap: json['cap']! as int,
  );
}

HeroBond _parseBond(Map<String, Object?> json) => HeroBond(
  id: json['id']! as String,
  name: json['name']! as String,
  heroIds: json.readList<String>('heroes'),
  stat: BoostStat.values.byName(json['stat']! as String),
  role: switch (json['role']) {
    final String role => HeroRole.values.byName(role),
    _ => null,
  },
);
