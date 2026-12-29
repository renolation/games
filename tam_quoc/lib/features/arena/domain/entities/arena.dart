import '../../../../core/entities/bounty.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/time/game_day.dart';

/// Thưởng cuối mùa cho các hạng tới [top].
typedef ArenaPrize = ({int top, Reward reward});

class ArenaRules {
  const ArenaRules({
    required this.turns,
    required this.seasonDays,
    required this.size,
    required this.strongest,
    required this.weakest,
    required this.winBounty,
    required this.prizes,
  });

  final int turns;
  final int seasonDays;

  /// Số người trên bảng, tính cả người chơi.
  final int size;

  /// Lực chiến của hạng đầu và hạng chót so với đội người chơi lúc mở mùa.
  final double strongest;
  final double weakest;
  final Bounty winBounty;
  final List<ArenaPrize> prizes;

  Reward prizeFor(int rank) =>
      prizes.where((prize) => rank <= prize.top).firstOrNull?.reward ??
      Reward.none;

  /// Lực chiến của đối thủ khởi đầu ở [seat], tính từ 1, so với đội người chơi.
  double strengthAt(int seat) =>
      strongest + (weakest - strongest) * (seat - 1) / (size - 2);
}

/// Một mùa võ đài. Đối thủ được dựng lại từ [seed] nên chỉ cần nhớ thứ hạng.
class ArenaSeason {
  const ArenaSeason({
    required this.start,
    required this.seed,
    required this.power,
    required this.level,
    required this.board,
    this.fights = 0,
    this.shuffles = 0,
  });

  factory ArenaSeason.open({
    required GameDay day,
    required int seed,
    required int power,
    required int level,
    required int size,
  }) => ArenaSeason(
    start: day,
    seed: seed,
    power: power,
    level: level,
    board: [for (var seat = 1; seat < size; seat++) seat, player],
  );

  /// Chỗ của người chơi trên [board].
  static const player = 0;

  final GameDay start;
  final int seed;

  /// Lực chiến và cấp trung bình của đội người chơi lúc mở mùa.
  final int power;
  final int level;

  /// Ai đứng hạng nào, hạng 1 đứng đầu.
  final List<int> board;
  final int fights;
  final int shuffles;

  int get rank => board.indexOf(player) + 1;
  int seatAt(int rank) => board[rank - 1];

  int daysLeft(GameDay today, ArenaRules rules) =>
      (rules.seasonDays - today.daysSince(start)).clamp(0, rules.seasonDays);

  /// Mùa cũng hết khi giờ máy bị chỉnh lùi về trước lúc mở mùa quá một ngày.
  bool isOver(GameDay today, ArenaRules rules) =>
      today.daysSince(start) >= rules.seasonDays || start.daysSince(today) > 1;

  /// Thắng người đứng trên thì đổi chỗ cho nhau.
  ArenaSeason settle(int seat, {required bool isWin}) {
    final mine = board.indexOf(player);
    final theirs = board.indexOf(seat);
    final next = [...board];
    if (isWin && theirs < mine) {
      next[theirs] = player;
      next[mine] = seat;
    }
    return _with(board: next, fights: fights + 1);
  }

  ArenaSeason shuffle() => _with(shuffles: shuffles + 1);

  ArenaSeason _with({List<int>? board, int? fights, int? shuffles}) =>
      ArenaSeason(
        start: start,
        seed: seed,
        power: power,
        level: level,
        board: board ?? this.board,
        fights: fights ?? this.fights,
        shuffles: shuffles ?? this.shuffles,
      );
}
