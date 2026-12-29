import '../../../../core/entities/formation_shape.dart';
import '../../../../core/entities/reward.dart';
import 'puzzle_hint.dart';

/// Một thế cờ tướng cho sẵn. Người chơi chỉ chọn chỗ đứng và người mở màn.
class Puzzle {
  const Puzzle({
    required this.name,
    required this.shape,
    required this.level,
    required this.stars,
    required this.heroIds,
    required this.enemyLevel,
    required this.enemyStars,
    required this.enemies,
    required this.seed,
    required this.roundGoal,
    required this.hint,
  });

  final String name;
  final FormationShape shape;
  final int level;
  final int stars;
  final List<String> heroIds;
  final int enemyLevel;
  final int enemyStars;

  /// Mã tướng địch theo ô.
  final Map<int, String> enemies;

  /// Cố định, để cùng cách xếp luôn ra cùng kết quả.
  final int seed;

  /// Thắng trong chừng này vòng thì được thêm một sao.
  final int roundGoal;
  final PuzzleHint hint;
}

class PuzzleBook {
  const PuzzleBook({
    required this.name,
    required this.lesson,
    required this.puzzles,
  });

  final String name;

  /// Điều mà cả quyển dạy.
  final String lesson;
  final List<Puzzle> puzzles;
}

class PuzzleRules {
  PuzzleRules({
    required this.version,
    required this.books,
    required this.firstWin,
    required this.milestones,
    required this.openAhead,
    required this.hintAfterLosses,
  });

  static const maxStars = 3;

  /// Phiên bản số liệu; tạo lại các thế thì tăng.
  final int version;
  final List<PuzzleBook> books;
  final Reward firstWin;
  final List<({int stars, Reward reward})> milestones;

  /// Số thế chưa giải luôn được mở, để kẹt một thế vẫn đi tiếp được.
  final int openAhead;
  final int hintAfterLosses;

  late final List<Puzzle> puzzles = [for (final book in books) ...book.puzzles];

  int get starTotal => puzzles.length * maxStars;

  /// Quyển chứa thế thứ [index].
  int bookOf(int index) {
    var left = index;
    for (final (number, book) in books.indexed) {
      if (left < book.puzzles.length) return number;
      left -= book.puzzles.length;
    }
    return books.length - 1;
  }

  /// Số thứ tự của thế đầu tiên trong một quyển.
  int firstOf(int book) => books
      .take(book)
      .fold(0, (sum, previous) => sum + previous.puzzles.length);
}
