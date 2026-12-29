import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../../battle/domain/services/battle_rules_parser.dart';
import '../domain/entities/tower.dart';

/// Tầng cao nhất đã qua.
const towerSlice = SaveSlice<int>('tower', decode: _decode, encode: _encode);

int _decode(Map<String, Object?> json) =>
    json.readInt('highest', max: TowerRules.floors);

Map<String, Object?> _encode(int highest) => {'highest': highest};

TowerRules parseTowerRules(Map<String, Object?> town) {
  final json = town['tower']! as Map<String, Object?>;
  final sweep = json['sweep']! as Map<String, Object?>;
  FloorGift gift(Object? raw) {
    final [base as int, every as int] = raw! as List<Object?>;
    return (base: base, every: every);
  }

  return TowerRules(
    turns: json['turns']! as int,
    scale: (json['scale']! as num).toDouble(),
    ember: gift(json['ember']),
    pill: gift(json['pill']),
    jade: json['jade']! as int,
    jadeAtTen: json['jadeAtTen']! as int,
    sweepMinutes: sweep['minutes']! as int,
    sweepEmber: gift(sweep['ember']),
    sweepPill: gift(sweep['pill']),
    floorRules: [
      for (final row in json['rules']! as List<Object?>)
        if (row case {
          'name': final String name,
          'text': final String text,
          'rules': final Map<String, Object?> rules,
        })
          (name: name, text: text, rules: BattleRulesParser.parse(rules)),
    ],
  );
}
