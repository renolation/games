import '../../../core/entities/formation_shape.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/puzzle.dart';
import '../domain/entities/puzzle_hint.dart';
import '../domain/entities/puzzle_log.dart';

const puzzleSlice = SaveSlice<PuzzleLog>(
  'puzzle',
  decode: _decode,
  encode: _encode,
);

const _solved = 1;
const _fast = 2;
const _unhurt = 4;

PuzzleLog _decode(Map<String, Object?> json) => PuzzleLog(
  records: {
    for (final raw in json.readList<Map<String, Object?>>('records'))
      raw.readInt('puzzle'): PuzzleRecord(
        isSolved: raw.readInt('marks') & _solved != 0,
        isFast: raw.readInt('marks') & _fast != 0,
        isUnhurt: raw.readInt('marks') & _unhurt != 0,
        losses: raw.readInt('losses'),
      ),
  },
  claimed: json.readList<int>('claimed').toSet(),
);

Map<String, Object?> _encode(PuzzleLog log) => {
  'records': [
    for (final MapEntry(key: index, value: record) in log.records.entries)
      {
        'puzzle': index,
        'marks':
            (record.isSolved ? _solved : 0) |
            (record.isFast ? _fast : 0) |
            (record.isUnhurt ? _unhurt : 0),
        'losses': record.losses,
      },
  ],
  'claimed': log.claimed.toList(),
};

PuzzleRules parsePuzzleRules(Map<String, Object?> json) => PuzzleRules(
  version: json['version']! as int,
  openAhead: json['openAhead']! as int,
  hintAfterLosses: json['hintAfterLosses']! as int,
  firstWin: Reward.fromJson(json.readObject('firstWin')),
  milestones: [
    for (final raw in json.readList<Map<String, Object?>>('milestones'))
      (
        stars: raw['stars']! as int,
        reward: Reward.fromJson(raw.readObject('reward')),
      ),
  ],
  books: [
    for (final raw in json.readList<Map<String, Object?>>('books'))
      PuzzleBook(
        name: raw['name']! as String,
        lesson: raw['lesson']! as String,
        puzzles: [
          for (final puzzle in raw.readList<Map<String, Object?>>('puzzles'))
            _parsePuzzle(puzzle),
        ],
      ),
  ],
);

Puzzle _parsePuzzle(Map<String, Object?> json) {
  final hint = json.readObject('hint');
  return Puzzle(
    name: json['name']! as String,
    shape: FormationShape.values.byName(json['shape']! as String),
    level: json['level']! as int,
    stars: json['stars']! as int,
    heroIds: json.readList<String>('heroes'),
    enemyLevel: json['enemyLevel']! as int,
    enemyStars: json['enemyStars']! as int,
    enemies: {
      for (final MapEntry(:key, :value) in json.readObject('enemies').entries)
        int.parse(key): value! as String,
    },
    seed: json['seed']! as int,
    roundGoal: json['roundGoal']! as int,
    hint: PuzzleHint(
      PuzzleHintKind.values.byName(hint['kind']! as String),
      hint['hero']! as String,
      otherId: hint['other'] as String?,
    ),
  );
}
