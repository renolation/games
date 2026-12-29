import 'puzzle_plan.dart';

enum PuzzleHintKind {
  front,
  notFront,
  back,
  notBack,

  /// Đứng cùng dãy với một tướng địch.
  facing,

  /// Không đứng cùng dãy với một tướng địch.
  notFacing,
  topLane,
  middleLane,
  bottomLane,
  opener,

  /// Người mở màn là một trong hai người.
  openerAmong,
}

/// Một điều đúng với mọi cách xếp thắng của một thế. Lưu dạng dữ liệu để test
/// thử lại được trên tất cả cách xếp.
class PuzzleHint {
  const PuzzleHint(this.kind, this.heroId, {this.otherId});

  final PuzzleHintKind kind;
  final String heroId;

  /// Tướng địch được nhắc tới, hoặc người mở màn thứ hai.
  final String? otherId;

  bool holds(PuzzlePlan plan, Map<int, String> enemies) {
    final slot = plan.slotOf(heroId)!;
    final row = (slot - 1) ~/ 3;
    final lane = (slot - 1) % 3;
    bool isFacing() => enemies.entries.any(
      (enemy) => enemy.value == otherId && (enemy.key - 1) % 3 == lane,
    );
    return switch (kind) {
      PuzzleHintKind.front => row == 0,
      PuzzleHintKind.notFront => row != 0,
      PuzzleHintKind.back => row == 2,
      PuzzleHintKind.notBack => row != 2,
      PuzzleHintKind.facing => isFacing(),
      PuzzleHintKind.notFacing => !isFacing(),
      PuzzleHintKind.topLane => lane == 0,
      PuzzleHintKind.middleLane => lane == 1,
      PuzzleHintKind.bottomLane => lane == 2,
      PuzzleHintKind.opener => plan.openerId == heroId,
      PuzzleHintKind.openerAmong =>
        plan.openerId == heroId || plan.openerId == otherId,
    };
  }
}
