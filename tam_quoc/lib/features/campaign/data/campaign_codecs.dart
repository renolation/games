import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/campaign_progress.dart';
import '../domain/entities/idle_rules.dart';
import '../domain/entities/milestone.dart';
import '../domain/entities/stage.dart';

const campaignSlice = SaveSlice<CampaignProgress>(
  'campaign',
  decode: _decode,
  encode: _encode,
);

CampaignProgress _decode(Map<String, Object?> json) {
  final cleared = json.readObject('cleared');
  final idleSince = json['idleSince'];
  return CampaignProgress(
    cleared: {
      for (final difficulty in Difficulty.values)
        difficulty: cleared.readInt(difficulty.name, max: Stage.count),
    },
    difficulty:
        json.readEnum('difficulty', Difficulty.values) ?? Difficulty.normal,
    idleSince: idleSince is int
        ? DateTime.fromMillisecondsSinceEpoch(idleSince)
        : null,
    claimedMilestones: json.readList<int>('claimedMilestones').toSet(),
    keptUnlocks: {
      for (final name in json.readList<String>('keptUnlocks'))
        ?KeptUnlock.values.asNameMap()[name],
    },
    hasJustLost: json.readBool('hasJustLost', fallback: false),
  );
}

Map<String, Object?> _encode(CampaignProgress progress) => {
  'cleared': {
    for (final MapEntry(:key, :value) in progress.cleared.entries)
      key.name: value,
  },
  'difficulty': progress.difficulty.name,
  'idleSince': ?progress.idleSince?.millisecondsSinceEpoch,
  'claimedMilestones': progress.claimedMilestones.toList(),
  'keptUnlocks': [for (final kept in progress.keptUnlocks) kept.name],
  if (progress.hasJustLost) 'hasJustLost': true,
};

/// Đọc `stages.json`; sai thì ném lỗi vì là lỗi bản dựng.
CampaignMap parseCampaignMap(Map<String, Object?> json) {
  final chapters = [
    for (final raw
        in (json['chapters']! as List<Object?>).cast<Map<String, Object?>>())
      (
        name: raw['name']! as String,
        stages: (raw['stages']! as List<Object?>).cast<String>(),
      ),
  ];
  final difficulties = json['difficulties']! as Map<String, Object?>;
  return CampaignMap(
    chapters: [for (final chapter in chapters) chapter.name],
    stages: {
      for (final difficulty in Difficulty.values)
        difficulty: [
          for (final (index, raw)
              in (difficulties[difficulty.name]! as List<Object?>)
                  .cast<Map<String, Object?>>()
                  .indexed)
            _stage(
              difficulty,
              index + 1,
              chapters[index ~/ Stage.perChapter].stages[index %
                  Stage.perChapter],
              raw,
            ),
        ],
    },
  );
}

Stage _stage(
  Difficulty difficulty,
  int number,
  String name,
  Map<String, Object?> json,
) => Stage(
  difficulty: difficulty,
  number: number,
  name: name,
  bossId: json['boss'] as String?,
  enemies: [
    for (final raw in (json['enemies']! as List<Object?>).cast<List<Object?>>())
      (
        heroId: raw[0]! as String,
        slot: raw[1]! as int,
        level: raw[2]! as int,
        scale: (raw[3]! as num).toDouble(),
      ),
  ],
  vigor: (json['vigor'] as num?)?.toDouble() ?? 1,
  reward: Reward.fromJson({
    ...json['reward']! as Map<String, Object?>,
    ItemKind.ssrShard.name: json['ssrShards'],
  }),
);

List<Milestone> parseMilestones(Map<String, Object?> economy) => [
  for (final raw
      in (economy['milestones']! as List<Object?>).cast<Map<String, Object?>>())
    (
      stage: raw['stage']! as int,
      reward: Reward.fromJson(raw['reward']! as Map<String, Object?>),
    ),
];

IdleRules parseIdleRules(Map<String, Object?> economy) {
  final json = economy['idle']! as Map<String, Object?>;
  final weights = json['stageWeight']! as Map<String, Object?>;
  IdleRate rate(String key) {
    final [base as num, perStage as num] = json[key]! as List<Object?>;
    return (base: base.toDouble(), perStage: perStage.toDouble());
  }

  return IdleRules(
    goldPerMinute: rate('goldPerMinute'),
    expPerMinute: rate('expPerMinute'),
    pillPerHour: rate('pillPerHour'),
    chestPerHour: (json['chestPerHour']! as num).toDouble(),
    stageWeight: {
      for (final difficulty in Difficulty.values)
        difficulty: (weights[difficulty.name]! as num).toDouble(),
    },
    capacity: Duration(hours: json['hours']! as int),
    startWith: Duration(hours: json['startHours']! as int),
  );
}
