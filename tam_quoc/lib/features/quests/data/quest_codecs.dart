import '../../../core/entities/activity.dart';
import '../../../core/entities/bounty.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/quest_book.dart';

const questSlice = SaveSlice<QuestLog>(
  'quests',
  decode: _decode,
  encode: _encode,
);

QuestLog _decode(Map<String, Object?> json) => QuestLog(
  week: json.readInt('week'),
  weekClaims: json.readList<String>('weekClaims').toSet(),
  chapter: json.readInt('chapter'),
  storyClaims: json.readList<String>('storyClaims').toSet(),
);

Map<String, Object?> _encode(QuestLog log) => {
  'week': log.week,
  'weekClaims': log.weekClaims.toList(),
  'chapter': log.chapter,
  'storyClaims': log.storyClaims.toList(),
};

QuestBook parseQuestBook(Map<String, Object?> town) {
  final json = town['quests']! as Map<String, Object?>;
  Map<String, Object?> part(String key) => json[key]! as Map<String, Object?>;
  final story = part('story');
  return QuestBook(
    tasks: {
      for (final period in QuestPeriod.values)
        period: [
          for (final raw in _objects(part(period.name)['tasks']))
            QuestTask(
              activity: Activity.values.byName(raw['activity']! as String),
              need: raw['need']! as int,
              points: raw['points']! as int,
              feature: switch (raw['feature']) {
                final String name => GameFeature.values.byName(name),
                _ => null,
              },
            ),
        ],
    },
    chests: {
      for (final period in QuestPeriod.values)
        period: _bounties(part(period.name)['chests']),
    },
    chapters: [
      for (final chapter in story['chapters']! as List<Object?>)
        [
          for (final raw in _objects(chapter))
            StoryGoal(
              GoalKind.values.byName(raw.keys.single),
              raw.values.single! as int,
            ),
        ],
    ],
    storyChests: _bounties(story['chests']),
    goalReward: Reward.fromJson(story['goalReward']! as Map<String, Object?>),
  );
}

Iterable<Map<String, Object?>> _objects(Object? list) =>
    (list! as List<Object?>).cast<Map<String, Object?>>();

List<Bounty> _bounties(Object? list) =>
    _objects(list).map(Bounty.fromJson).toList();
