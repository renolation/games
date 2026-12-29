import '../../../core/entities/bounty.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/time/game_day.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/arena.dart';

/// Mùa đang chơi; null khi chưa mở võ đài lần nào.
class ArenaSave {
  const ArenaSave([this.season]);

  final ArenaSeason? season;
}

const arenaSlice = SaveSlice<ArenaSave>(
  'arena',
  decode: _decode,
  encode: _encode,
);

ArenaSave _decode(Map<String, Object?> json) {
  final board = json.readList<int>('board');
  // Bảng hỏng thì bỏ cả mùa, mở mùa mới thay vì đoán thứ hạng.
  final isWhole =
      board.length > 1 &&
      board.toSet().length == board.length &&
      board.every((seat) => seat >= 0 && seat < board.length);
  final power = json.readInt('power');
  if (!isWhole || power == 0) return const ArenaSave();
  return ArenaSave(
    ArenaSeason(
      start: GameDay(json.readInt('start')),
      seed: json.readInt('seed'),
      power: power,
      level: json.readInt('level', fallback: 1, min: 1),
      board: board,
      fights: json.readInt('fights'),
      shuffles: json.readInt('shuffles'),
    ),
  );
}

Map<String, Object?> _encode(ArenaSave save) => switch (save.season) {
  null => const {},
  final season => {
    'start': season.start.number,
    'seed': season.seed,
    'power': season.power,
    'level': season.level,
    'board': season.board,
    'fights': season.fights,
    'shuffles': season.shuffles,
  },
};

ArenaRules parseArenaRules(Map<String, Object?> town) {
  final json = town['arena']! as Map<String, Object?>;
  return ArenaRules(
    turns: json['turns']! as int,
    seasonDays: json['seasonDays']! as int,
    size: json['size']! as int,
    strongest: (json['strongest']! as num).toDouble(),
    weakest: (json['weakest']! as num).toDouble(),
    winBounty: Bounty.fromJson(json['win']! as Map<String, Object?>),
    prizes: [
      for (final raw
          in (json['prizes']! as List<Object?>).cast<Map<String, Object?>>())
        (
          top: raw['top']! as int,
          reward: Reward.fromJson(raw['reward']! as Map<String, Object?>),
        ),
    ],
  );
}
