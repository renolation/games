// Công cụ dòng lệnh, in tiến độ ra màn hình.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:tam_quoc/core/entities/formation_shape.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/data/hero_catalog_parser.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_profile.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle_hint.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle_plan.dart';
import 'package:tam_quoc/features/puzzle/domain/services/puzzle_solver.dart';

/// Tạo `assets/data/puzzles.json`: sinh thế ngẫu nhiên, đánh thử mọi cách xếp,
/// chỉ giữ thế vừa khó vừa có một gợi ý đúng với mọi cách thắng.
///
/// Chạy từ thư mục game (khoảng một phút):
/// `dart compile exe tool/build_puzzles.dart -o /tmp/puzzles && /tmp/puzzles`
Future<void> main() async {
  final heroes = HeroCatalogParser.parse(
    File('assets/data/heroes.json').readAsStringSync(),
  );
  // Mỗi quyển chia nhiều phần chạy song song; hạt giống riêng nên kết quả
  // không phụ thuộc phần nào xong trước.
  final parts = await [
    for (final (book, _) in _books.indexed)
      for (var from = 0; from < 10; from += _partSize)
        Isolate.run(
          () => _Builder(
            heroes,
            _books[book],
            GameRandom(7100 + book * 100 + from),
          ).build(from),
        ),
  ].wait;
  const partCount = 10 ~/ _partSize;
  final books = [
    for (final (index, book) in _books.indexed)
      {
        'name': book.name,
        'lesson': book.lesson,
        'puzzles': [
          for (final part in parts.skip(index * partCount).take(partCount))
            ...part,
        ],
      },
  ];
  File('assets/data/puzzles.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'openAhead': 3,
      'hintAfterLosses': 3,
      'firstWin': {'jade': 10},
      'milestones': _milestones,
      'books': books,
    })}\n',
  );
}

const _partSize = 5;

const _milestones = [
  {
    'stars': 15,
    'reward': {'recruitOrder': 1},
  },
  {
    'stars': 35,
    'reward': {'jade': 100},
  },
  {
    'stars': 50,
    'reward': {'recruitOrder': 3},
  },
  {
    'stars': 75,
    'reward': {'jade': 100},
  },
  {
    'stars': 100,
    'reward': {'recruitOrder': 3},
  },
  {
    'stars': 130,
    'reward': {'jade': 150},
  },
  {
    'stars': 160,
    'reward': {'recruitOrder': 5},
  },
  {
    'stars': 180,
    'reward': {'recruitOrder': 10},
  },
];

class _Book {
  const _Book({
    required this.name,
    required this.lesson,
    required this.names,
    required this.level,
    required this.stars,
    required this.hints,
    this.needsCounter = false,
    this.needsCare = false,
  });

  final String name;
  final String lesson;
  final List<String> names;
  final int level;
  final int stars;
  final Set<PuzzleHintKind> hints;

  /// Gợi ý nói về hai tướng khắc nhau.
  final bool needsCounter;

  /// Gợi ý nói về tướng biết hồi máu hoặc tạo khiên cho đội.
  final bool needsCare;
}

const _rows = {
  PuzzleHintKind.front,
  PuzzleHintKind.notFront,
  PuzzleHintKind.back,
  PuzzleHintKind.notBack,
};
const _lanes = {
  PuzzleHintKind.facing,
  PuzzleHintKind.notFacing,
  PuzzleHintKind.topLane,
  PuzzleHintKind.middleLane,
  PuzzleHintKind.bottomLane,
};

const _books = [
  _Book(
    name: 'Trước Và Sau',
    lesson: 'Người đứng trước chịu đòn thay cho người đứng sau.',
    names: [
      'Bước Ra Sân',
      'Tấm Khiên Đầu',
      'Lùi Một Bước',
      'Cửa Trại Hẹp',
      'Che Mưa Tên',
      'Gió Lùa Sau Lưng',
      'Hàng Rào Tre',
      'Đứng Sau Bóng Cờ',
      'Chặn Đầu Dốc',
      'Hai Lớp Cửa',
    ],
    level: 10,
    stars: 1,
    hints: _rows,
  ),
  _Book(
    name: 'Đứng Đúng Chỗ',
    lesson: 'Đòn thường tìm địch cùng dãy trước. Chọn dãy là chọn đối thủ.',
    names: [
      'Ba Ngả Đường',
      'Lối Mòn Bên Suối',
      'Chọn Bạn Chọn Thù',
      'Đường Trên Vắng',
      'Giữ Cầu',
      'Né Mũi Giáo',
      'Lệch Một Hàng',
      'Ngõ Cụt',
      'Đối Mặt',
      'Ngã Ba Sông',
    ],
    level: 20,
    stars: 1,
    hints: _lanes,
  ),
  _Book(
    name: 'Tiếng Trống Đầu',
    lesson: 'Người mở màn tung ultimate ngay lượt đầu. Ai xứng đáng nhất?',
    names: [
      'Hồi Trống Thứ Nhất',
      'Ra Tay Trước',
      'Lửa Bén Rơm',
      'Một Tiếng Quát',
      'Nhát Chém Đầu',
      'Chớp Thời Cơ',
      'Gió Đổi Chiều',
      'Mưu Đi Trước',
      'Không Đợi Sáng',
      'Mở Tiệc Lớn',
    ],
    level: 30,
    stars: 1,
    hints: {PuzzleHintKind.opener, PuzzleHintKind.openerAmong},
  ),
  _Book(
    name: 'Khắc Chế',
    lesson:
        'Ngụy khắc Thục, Thục khắc Ngô, Ngô khắc Ngụy. Thần và Ma khắc nhau.',
    names: [
      'Nước Dập Lửa',
      'Ba Phe Một Bàn',
      'Kỳ Phùng Địch Thủ',
      'Oan Gia Ngõ Hẹp',
      'Trời Và Đất',
      'Bùa Gặp Kiếm',
      'Đúng Người Đúng Việc',
      'Tránh Voi',
      'Vòng Tròn Khép',
      'Lấy Khéo Thắng Mạnh',
    ],
    level: 40,
    stars: 2,
    hints: {PuzzleHintKind.facing, PuzzleHintKind.notFacing},
    needsCounter: true,
  ),
  _Book(
    name: 'Giữ Người',
    lesson: 'Hồi máu và khiên chỉ có ích khi người giữ chúng còn đứng vững.',
    names: [
      'Bát Thuốc Nóng',
      'Chén Trà Hồi Sức',
      'Băng Vết Thương',
      'Áo Giáp Chung',
      'Bền Hơn Đá',
      'Thầy Thuốc Ra Trận',
      'Canh Lửa Đêm',
      'Gốc Cây Già',
      'Sống Lâu Thắng Lớn',
      'Không Ai Ở Lại',
    ],
    level: 50,
    stars: 2,
    hints: {..._rows, ..._lanes, PuzzleHintKind.opener},
    needsCare: true,
  ),
  _Book(
    name: 'Tàn Cuộc',
    lesson: 'Gộp mọi điều đã học. Mỗi thế chỉ có vài lối ra.',
    names: [
      'Cờ Tàn Gió Nổi',
      'Vây Ba Mặt',
      'Đường Lui Đã Dứt',
      'Trăng Lặn Đầu Non',
      'Mười Phần Chết Một',
      'Thành Trống',
      'Cầu Gãy',
      'Quân Cờ Cuối',
      'Sương Tan',
      'Nước Cờ Hay Nhất',
    ],
    level: 60,
    stars: 3,
    hints: {..._rows, ..._lanes, PuzzleHintKind.opener},
  ),
];

class _Builder {
  _Builder(this.heroes, this.book, this.random) : pool = heroes.values.toList();

  final Map<String, HeroProfile> heroes;
  final _Book book;
  final GameRandom random;

  /// Đội đã có mặt ở thế khác trong quyển.
  final used = <String>{};
  final List<HeroProfile> pool;
  final hintUses = <String, int>{};

  List<Map<String, Object?>> build(int from) {
    final puzzles = <Puzzle>[];
    while (puzzles.length < _partSize) {
      final puzzle = _attempt(from + puzzles.length);
      if (puzzle != null) puzzles.add(puzzle);
    }
    print('${book.name}, từ thế ${from + 1}: xong');
    return [for (final puzzle in puzzles) _encode(puzzle)];
  }

  int _roll(int count) => (random.nextDouble() * count).floor();

  List<T> _draw<T>(List<T> from, int count) {
    final left = [...from];
    return [for (var i = 0; i < count; i++) left.removeAt(_roll(left.length))];
  }

  bool get _isFirstBook => book == _books.first;
  bool get _isLastBook => book == _books.last;

  (double, double) _range(int index) => _isFirstBook && index < 3
      ? (0.15, 0.4)
      : _isLastBook
      ? (0.02, 0.06)
      : book.hints.length > 2
      ? (0.03, 0.12)
      : (0.02, 0.08);

  Puzzle? _attempt(int index) {
    final count = _isFirstBook
        ? (index < 3
              ? 3
              : index < 7
              ? 4
              : 5)
        : 5;
    final team = _draw(pool, count);
    if (!team.any((hero) => hero.role == HeroRole.guardian)) return null;
    if (team.where((hero) => hero.role == HeroRole.support).length > 1) {
      return null;
    }
    final key = ([for (final hero in team) hero.id]..sort()).join();
    if (used.contains(key)) return null;
    final foes = _draw([
      for (final hero in pool)
        if (!team.contains(hero)) hero,
    ], count);
    final spots = _draw(_pick(FormationShape.values).slots, count)..sort();
    final shape = _pick(FormationShape.values);
    final seed = 1 + _roll(1 << 20);

    Puzzle at(int enemyLevel, {int roundGoal = 20, PuzzleHint? hint}) => Puzzle(
      name: book.names[index],
      shape: shape,
      level: book.level,
      stars: book.stars,
      heroIds: [for (final hero in team) hero.id],
      enemyLevel: enemyLevel,
      enemyStars: book.stars,
      enemies: {for (final (i, slot) in spots.indexed) slot: foes[i].id},
      seed: seed,
      roundGoal: roundGoal,
      hint: hint ?? PuzzleHint(PuzzleHintKind.opener, team.first.id),
    );

    final (low, high) = _range(index);
    var floor = 1;
    var ceiling = book.level * 3;
    while (floor <= ceiling) {
      final level = (floor + ceiling) ~/ 2;
      final puzzle = at(level);
      final plans = PuzzleSolver.plansOf(puzzle).toList();
      // Đo thử một phần trước, chỉ thế gần đạt mới đánh hết mọi cách xếp.
      const sample = 90;
      var sampled = 0;
      for (var i = 0; i < sample; i++) {
        final plan = plans[i * 7919 % plans.length];
        if (PuzzleSolver.play(puzzle, plan, heroes).isWin) sampled++;
      }
      if (sampled / sample > high * 1.7) {
        floor = level + 1;
        continue;
      }
      if (sampled / sample < low * 0.4) {
        ceiling = level - 1;
        continue;
      }
      final wins = <PuzzlePlan>[];
      int? goal;
      PuzzlePlan? best;
      final hints = _candidates(puzzle).toList();
      for (var i = 0; i < plans.length; i++) {
        final plan = plans[i * 7919 % plans.length];
        final report = PuzzleSolver.play(puzzle, plan, heroes);
        if (!report.isWin) continue;
        wins.add(plan);
        // Không còn điều gì đúng với mọi cách thắng thì bỏ sớm.
        hints.removeWhere((hint) => !hint.holds(plan, puzzle.enemies));
        if (hints.isEmpty) break;
        if (PuzzleSolver.judge(puzzle, report).isUnhurt &&
            (goal == null || report.rounds < goal)) {
          goal = report.rounds;
          best = plan;
        }
      }
      if (hints.isEmpty) return null;
      final share = wins.length / plans.length;
      if (share > high) {
        floor = level + 1;
        continue;
      }
      if (share < low) {
        ceiling = level - 1;
        continue;
      }
      if (goal == null || best == null) return null;
      final hint = _hintFor(puzzle, hints, plans);
      if (hint == null || !_isFair(puzzle, best, plans)) return null;
      // Vào thế rồi bấm đánh luôn thì không được thắng.
      final opening = PuzzleSolver.openingPlan(puzzle);
      if (PuzzleSolver.play(puzzle, opening, heroes).isWin) return null;
      used.add(key);
      final subject = hint.heroId;
      hintUses
        ..update(subject, (it) => it + 1, ifAbsent: () => 1)
        ..update(hint.kind.name, (it) => it + 1, ifAbsent: () => 1);
      print(
        '  ${index + 1}. ${book.names[index]}: ${wins.length}/${plans.length}'
        ' thắng, địch cấp $level, $goal vòng, ${hint.kind.name} $subject'
        ' ${hint.otherId ?? ''}',
      );
      return at(level, roundGoal: goal, hint: hint);
    }
    return null;
  }

  T _pick<T>(List<T> from) => from[_roll(from.length)];

  /// Lời giải phải thắng nhờ cách xếp chứ không nhờ may: đổi hạt giống vẫn
  /// thắng nhiều hơn hẳn cách xếp bừa.
  bool _isFair(Puzzle puzzle, PuzzlePlan best, List<PuzzlePlan> plans) {
    const rounds = 40;
    var good = 0;
    var blind = 0;
    for (var i = 1; i <= rounds; i++) {
      bool wins(PuzzlePlan plan) =>
          PuzzleSolver.play(puzzle, plan, heroes, seed: 9000 + i).isWin;
      if (wins(best)) good++;
      if (wins(plans[i * 7919 % plans.length])) blind++;
    }
    return good >= rounds * 0.4 && good >= blind * 2;
  }

  PuzzleHint? _hintFor(
    Puzzle puzzle,
    List<PuzzleHint> hints,
    List<PuzzlePlan> plans,
  ) {
    PuzzleHint? best;
    var bestShare = 0.55;
    for (final hint in hints) {
      if ((hintUses[hint.heroId] ?? 0) >= 1) continue;
      final kindLimit = book.hints.length > 2 || _isFirstBook ? 2 : _partSize;
      if ((hintUses[hint.kind.name] ?? 0) >= kindLimit) continue;
      final share =
          plans.where((plan) => hint.holds(plan, puzzle.enemies)).length /
          plans.length;
      // Càng ít cách xếp thỏa thì gợi ý càng giúp được nhiều.
      if (share < bestShare) {
        bestShare = share;
        best = hint;
      }
    }
    return best;
  }

  Iterable<PuzzleHint> _candidates(Puzzle puzzle) sync* {
    for (final id in puzzle.heroIds) {
      final hero = heroes[id]!;
      if (book.needsCare && !_cares(hero)) continue;
      for (final kind in book.hints) {
        if (kind == PuzzleHintKind.openerAmong) {
          for (final other in puzzle.heroIds) {
            if (other.compareTo(id) > 0) {
              yield PuzzleHint(kind, id, otherId: other);
            }
          }
          continue;
        }
        if (_isFirstBook && !_teachesRows(hero, kind)) continue;
        if (kind != PuzzleHintKind.facing && kind != PuzzleHintKind.notFacing) {
          yield PuzzleHint(kind, id);
          continue;
        }
        for (final enemyId in puzzle.enemies.values) {
          final enemy = heroes[enemyId]!;
          if (book.needsCounter) {
            final isStrong = _beats(hero.faction, enemy.faction);
            final isWeak = _beats(enemy.faction, hero.faction);
            if (kind == PuzzleHintKind.facing && !isStrong) continue;
            if (kind == PuzzleHintKind.notFacing && (!isWeak || isStrong)) {
              continue;
            }
          }
          yield PuzzleHint(kind, id, otherId: enemyId);
        }
      }
    }
  }

  /// Quyển đầu dạy điều thường gặp: người trâu đứng trước, người mỏng đứng sau.
  static bool _teachesRows(HeroProfile hero, PuzzleHintKind kind) =>
      (kind == PuzzleHintKind.front || kind == PuzzleHintKind.notBack) ==
      (hero.role == HeroRole.guardian);

  static bool _cares(HeroProfile hero) =>
      hero.ultimate.allies != null &&
      (hero.ultimate.heal > 0 || hero.ultimate.shield > 0);

  static bool _beats(Faction a, Faction b) => switch (a) {
    Faction.wei => b == Faction.shu,
    Faction.shu => b == Faction.wu,
    Faction.wu => b == Faction.wei,
    Faction.divine => b == Faction.demon,
    Faction.demon => b == Faction.divine,
  };

  Map<String, Object?> _encode(Puzzle puzzle) => {
    'name': puzzle.name,
    'shape': puzzle.shape.name,
    'level': puzzle.level,
    'stars': puzzle.stars,
    'heroes': puzzle.heroIds,
    'enemyLevel': puzzle.enemyLevel,
    'enemyStars': puzzle.enemyStars,
    'enemies': {
      for (final MapEntry(:key, :value) in puzzle.enemies.entries)
        '$key': value,
    },
    'seed': puzzle.seed,
    'roundGoal': puzzle.roundGoal,
    'hint': {
      'kind': puzzle.hint.kind.name,
      'hero': puzzle.hint.heroId,
      'other': ?puzzle.hint.otherId,
    },
  };
}
