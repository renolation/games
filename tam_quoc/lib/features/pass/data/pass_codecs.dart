import '../../../core/entities/bounty.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../../battle/domain/entities/battle_rules.dart';
import '../../battle/domain/services/battle_rules_parser.dart';
import '../domain/entities/pass_buff.dart';
import '../domain/entities/pass_effect.dart';
import '../domain/entities/pass_node.dart';
import '../domain/entities/pass_rules.dart';
import '../domain/entities/pass_run.dart';

const passSlice = SaveSlice<PassLog>('pass', decode: _decode, encode: _encode);

PassLog _decode(Map<String, Object?> json) => PassLog(
  run: _decodeRun(json.readObject('run')),
  best: json.readInt('best'),
  week: json.readInt('week'),
  purchases: json.readObject('purchases').readCounts(),
);

Map<String, Object?> _encode(PassLog log) => {
  if (log.run case final run?) 'run': _encodeRun(run),
  'best': log.best,
  'week': log.week,
  'purchases': log.purchases,
};

PassRun? _decodeRun(Map<String, Object?> json) {
  final guestId = json.readString('guest');
  final power = json.readInt('power');
  if (guestId == null || power == 0) return null;
  final path = json.readList<int>('path');
  return PassRun(
    period: json.readInt('period'),
    seed: json.readInt('seed'),
    power: power,
    level: json.readInt('level', fallback: 1, min: 1),
    guestId: guestId,
    previousBest: json.readInt('previousBest'),
    pass: json.readInt('pass'),
    path: path.length > PassRules.layers ? const [] : path,
    health: {
      for (final MapEntry(:key, :value) in json.readObject('health').entries)
        if (value is num && value >= 0 && value < 1) key: value.toDouble(),
    },
    buffs: json
        .readObject('buffs')
        .readCounts()
        .map((key, level) => MapEntry(key, level.clamp(1, PassBuff.maxLevel))),
    offer: json.readList<String>('offer'),
    rerolls: json.readInt('rerolls'),
    wins: json.readInt('wins'),
    skips: json.readInt('skips'),
    merit: json.readInt('merit'),
    bought: json.readList<int>('bought').toSet(),
    isOver: json.readBool('isOver', fallback: false),
  );
}

Map<String, Object?> _encodeRun(PassRun run) => {
  'period': run.period,
  'seed': run.seed,
  'power': run.power,
  'level': run.level,
  'guest': run.guestId,
  'previousBest': run.previousBest,
  'pass': run.pass,
  'path': run.path,
  'health': run.health,
  'buffs': run.buffs,
  'offer': run.offer,
  'rerolls': run.rerolls,
  'wins': run.wins,
  'skips': run.skips,
  'merit': run.merit,
  'bought': run.bought.toList(),
  'isOver': run.isOver,
};

typedef _Json = Map<String, Object?>;

PassRules parsePassRules(Map<String, Object?> json) {
  Iterable<_Json> rows(String key) =>
      (json[key]! as List<Object?>).cast<_Json>();
  final rest = json['rest']! as _Json;
  final tiers = json['tiers']! as _Json;
  return PassRules(
    periodDays: json['periodDays']! as int,
    rerolls: json['rerolls']! as int,
    restHeal: rest['heal']! as int,
    restRevive: rest['revive']! as int,
    elitePower: _percent(json['elitePower']),
    bossPower: _percent(json['bossPower']),
    stages: [
      for (final row in rows('passes'))
        PassStage(
          name: row['name']! as String,
          bossId: row['boss']! as String,
          power: _percent(row['power']),
          merit: row['merit']! as int,
          gift: Reward.fromJson(row['gift']! as _Json),
        ),
    ],
    tierOdds: {
      for (final MapEntry(:key, :value) in tiers.entries)
        NodeKind.values.byName(key): (value! as List<Object?>).cast<int>(),
    },
    merchant: [
      for (final row in rows('merchant'))
        (price: row['price']! as int, effect: _effect(row)),
    ],
    shop: [
      for (final row in rows('shop'))
        PassOffer(
          key: row['key']! as String,
          bounty: Bounty.fromJson(row['reward']! as _Json),
          price: row['price']! as int,
          limit: row['limit']! as int,
        ),
    ],
    buffs: {for (final row in rows('buffs')) row['id']! as String: _buff(row)},
    events: [
      for (final row in rows('events'))
        PassEvent(
          id: row['id']! as String,
          title: row['title']! as String,
          text: row['text']! as String,
          heroId: row['hero']! as String,
          options: [
            for (final option
                in (row['options']! as List<Object?>).cast<_Json>())
              (name: option['name']! as String, effect: _effect(option)),
          ],
        ),
    ],
  );
}

double _percent(Object? raw) => (raw! as num) / 100;

PassEffect _effect(_Json json) => PassEffect(
  heal: json['heal'] as int? ?? 0,
  hurt: json['hurt'] as int? ?? 0,
  merit: json['merit'] as int? ?? 0,
  revive: json['revive'] as int? ?? 0,
  rerolls: json['reroll'] as int? ?? 0,
  buff: json.readEnum('buff', BuffTier.values),
  skipsBattle: json['skip'] != null,
);

PassBuff _buff(_Json json) {
  final values = (json['values']! as List<Object?>).cast<int>();
  return PassBuff(
    id: json['id']! as String,
    name: json['name']! as String,
    icon: json['icon']! as String,
    tier: BuffTier.values.byName(json['tier']! as String),
    text: json['text']! as String,
    values: values,
    sides: [
      for (final value in values)
        if (json['side'] case final _Json side)
          BattleRulesParser.side(_filled(side, value) as _Json)
        else
          SideRules.none,
    ],
    healsAfterWin: json['healAfterWin'] == true,
  );
}

/// Điền số của cấp vào mọi chỗ ghi `$v`.
Object? _filled(Object? raw, int value) => switch (raw) {
  r'$v' => value,
  final _Json map => {
    for (final MapEntry(:key, value: child) in map.entries)
      key: _filled(child, value),
  },
  final List<Object?> list => [for (final child in list) _filled(child, value)],
  _ => raw,
};
