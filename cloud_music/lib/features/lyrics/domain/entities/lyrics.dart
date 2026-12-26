class LyricLine {
  const LyricLine(this.text, {this.start = Duration.zero});

  /// Rỗng ở đoạn nhạc dạo.
  final String text;

  /// Chỉ có nghĩa khi `Lyrics.isSynced`.
  final Duration start;

  @override
  bool operator ==(Object other) =>
      other is LyricLine && other.text == text && other.start == start;

  @override
  int get hashCode => Object.hash(text, start);

  @override
  String toString() => '$start $text';
}

class Lyrics {
  /// Lời có thời gian. Sắp lại theo giờ vì [indexAt] cần đúng thứ tự.
  Lyrics.synced(Iterable<LyricLine> lines)
    : isSynced = true,
      lines = _sorted(lines);

  Lyrics.plain(Iterable<String> lines)
    : isSynced = false,
      lines = List.unmodifiable(lines.map(LyricLine.new));

  final bool isSynced;
  final List<LyricLine> lines;

  bool get isBlank => lines.every((line) => line.text.trim().isEmpty);

  /// Dòng đang hát ở [position]. Null khi chưa tới dòng đầu, hoặc lời không có
  /// thời gian.
  int? indexAt(Duration position) {
    if (!isSynced) return null;
    var low = 0;
    var high = lines.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (lines[middle].start <= position) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low == 0 ? null : low - 1;
  }

  /// Một bài có thể có nhiều bản lời. Ưu tiên bản có thời gian, rồi tới bản
  /// server xếp đầu.
  static Lyrics? pick(Iterable<Lyrics> candidates) {
    final usable = candidates.where((lyrics) => !lyrics.isBlank);
    return usable.where((lyrics) => lyrics.isSynced).firstOrNull ??
        usable.firstOrNull;
  }

  static List<LyricLine> _sorted(Iterable<LyricLine> lines) {
    // `List.sort` không giữ thứ tự các dòng trùng giờ, nên so thêm vị trí.
    final indexed = lines.indexed.toList()
      ..sort((a, b) {
        final byStart = a.$2.start.compareTo(b.$2.start);
        return byStart != 0 ? byStart : a.$1.compareTo(b.$1);
      });
    return List.unmodifiable(indexed.map((entry) => entry.$2));
  }
}
