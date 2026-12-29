import '../../../core/entities/bounty.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../../battle/domain/services/battle_rules_parser.dart';
import '../domain/entities/daily_boss.dart';

const dailyBossSlice = SaveSlice<DailyBossLog>(
  'dailyBoss',
  decode: _decode,
  encode: _encode,
);

DailyBossLog _decode(Map<String, Object?> json) => DailyBossLog(
  records: json.readObject('records').readCounts(),
  openerId: json.readString('opener'),
);

Map<String, Object?> _encode(DailyBossLog log) => {
  'records': log.records,
  'opener': ?log.openerId,
};

DailyBossRules parseDailyBossRules(Map<String, Object?> trials) {
  final json = trials['dailyBoss']! as Map<String, Object?>;
  return DailyBossRules(
    turns: json['turns']! as int,
    health: (json['health']! as num).toDouble(),
    bosses: [
      for (final raw in json['bosses']! as List<Object?>)
        _boss(raw! as Map<String, Object?>),
    ],
    tiers: [
      for (final raw in json['tiers']! as List<Object?>)
        _tier(raw! as Map<String, Object?>),
    ],
  );
}

DailyBoss _boss(Map<String, Object?> json) => DailyBoss(
  heroId: json['hero']! as String,
  shortName: json['short']! as String,
  ruleName: json['rule']! as String,
  ruleText: json['text']! as String,
  hint: json['hint']! as String,
  attack: (json['attack']! as num).toDouble(),
  par: (json['par']! as num).toDouble(),
  minions: json.readList<String>('minions'),
  rules: BattleRulesParser.parse(json['rules']! as Map<String, Object?>),
);

BossTier _tier(Map<String, Object?> json) => BossTier(
  ratio: (json['ratio']! as num).toDouble(),
  bounty: Bounty.fromJson(json['reward']! as Map<String, Object?>),
);
