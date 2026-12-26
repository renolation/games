import 'entities/lyrics.dart';

final _time = RegExp(r'^\s*\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
final _wordTime = RegExp(r'<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>');
final _info = RegExp(
  r'^\s*\[(ar|al|ti|au|by|re|ve|la|tool|length|offset)\s*:(.*)\]\s*$',
  caseSensitive: false,
);

/// Đọc lời dạng LRC. Chữ không có giờ thì thành lời thường.
Lyrics parseLrc(String text) {
  final timed = <LyricLine>[];
  final plain = <String>[];
  var offset = Duration.zero;
  for (final raw in text.trim().split(RegExp(r'\r\n|\r|\n'))) {
    final info = _info.firstMatch(raw);
    if (info != null) {
      if (info.group(1)!.toLowerCase() == 'offset') {
        offset = Duration(
          milliseconds: int.tryParse(info.group(2)!.trim()) ?? 0,
        );
      }
      continue;
    }
    // Câu lặp lại được ghi một lần với nhiều giờ ở đầu.
    final starts = <Duration>[];
    var rest = raw;
    for (
      var m = _time.firstMatch(rest);
      m != null;
      m = _time.firstMatch(rest)
    ) {
      starts.add(
        Duration(
          minutes: int.parse(m.group(1)!),
          seconds: int.parse(m.group(2)!),
          milliseconds: int.parse((m.group(3) ?? '').padRight(3, '0')),
        ),
      );
      rest = rest.substring(m.end);
    }
    final words = rest.replaceAll(_wordTime, '').trim();
    plain.add(words);
    timed.addAll([for (final start in starts) LyricLine(words, start: start)]);
  }
  // Có phần mềm gắn 00:00 cho mọi dòng khi không biết giờ.
  final isTimed = timed.map((line) => line.start).toSet().length > 1;
  if (!isTimed) return Lyrics.plain(plain);
  return Lyrics.synced([
    for (final line in timed)
      LyricLine(
        line.text,
        // Theo quy ước LRC, số dương là hiện sớm hơn.
        start: line.start > offset ? line.start - offset : Duration.zero,
      ),
  ]);
}
