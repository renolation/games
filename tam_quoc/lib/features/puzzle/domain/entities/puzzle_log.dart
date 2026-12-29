import 'dart:math';

import 'puzzle.dart';

/// Các sao đã có và số lần thua của một thế. Sao cộng dồn qua nhiều lần đánh.
class PuzzleRecord {
  const PuzzleRecord({
    this.isSolved = false,
    this.isFast = false,
    this.isUnhurt = false,
    this.losses = 0,
  });

  static const none = PuzzleRecord();

  final bool isSolved;
  final bool isFast;
  final bool isUnhurt;
  final int losses;

  int get stars => [isSolved, isFast, isUnhurt].where((it) => it).length;

  PuzzleRecord after({
    required bool isWin,
    required bool isFast,
    required bool isUnhurt,
  }) => PuzzleRecord(
    isSolved: isSolved || isWin,
    isFast: this.isFast || isFast,
    isUnhurt: this.isUnhurt || isUnhurt,
    losses: isWin || isSolved ? losses : losses + 1,
  );
}

class PuzzleLog {
  const PuzzleLog({this.records = const {}, this.claimed = const {}});

  /// Theo số thứ tự của thế, từ 0.
  final Map<int, PuzzleRecord> records;

  /// Các mốc sao đã nhận quà.
  final Set<int> claimed;

  PuzzleRecord of(int index) => records[index] ?? PuzzleRecord.none;

  int get solved => records.values.where((record) => record.isSolved).length;
  int get stars => records.values.fold(0, (sum, it) => sum + it.stars);

  int starsIn(PuzzleRules rules, int book) {
    final first = rules.firstOf(book);
    return Iterable<int>.generate(rules.books[book].puzzles.length)
        .fold(0, (sum, index) => sum + of(first + index).stars);
  }

  /// Các thế chưa giải đang mở; trống là đã giải hết.
  List<int> openIn(PuzzleRules rules) => [
    for (var index = 0; index < rules.puzzles.length; index++)
      if (!of(index).isSolved) index,
  ].take(rules.openAhead).toList();

  bool isOpen(PuzzleRules rules, int index) =>
      of(index).isSolved || openIn(rules).contains(index);

  /// Số lần thua còn thiếu để xem gợi ý; 0 là xem được.
  int lossesToHint(PuzzleRules rules, int index) =>
      of(index).isSolved ? 0 : max(0, rules.hintAfterLosses - of(index).losses);

  PuzzleLog withRecord(int index, PuzzleRecord record) =>
      PuzzleLog(records: {...records, index: record}, claimed: claimed);

  PuzzleLog withClaimed(Iterable<int> stars) =>
      PuzzleLog(records: records, claimed: {...claimed, ...stars});
}
