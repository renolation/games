import 'package:cloud_music/features/lyrics/domain/lrc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<(int, String)> timed(String text) => [
    for (final line in parseLrc(text).lines)
      (line.start.inMilliseconds, line.text),
  ];

  test('giờ có 0, 2 hoặc 3 số lẻ, câu lặp ghi một lần', () {
    expect(
      timed('[ti:Song]\r\n[00:05]a\r\n[00:12.50][01:02.005] b \r\n[00:20:10]'),
      [(5000, 'a'), (12500, 'b'), (20100, ''), (62005, 'b')],
    );
  });

  test('bỏ giờ của từng chữ', () {
    expect(timed('[00:01.00]<00:01.00>Hello <00:01.50>there\n[00:03.00]x'), [
      (1000, 'Hello there'),
      (3000, 'x'),
    ]);
  });

  test('offset dương là hiện sớm hơn, không âm', () {
    expect(timed('[offset:+500]\n[00:00.20]a\n[00:02.00]b'), [
      (0, 'a'),
      (1500, 'b'),
    ]);
    expect(timed('[offset:-500]\n[00:01.00]a\n[00:02.00]b').first.$1, 1500);
  });

  test('không có giờ thật thì là lời thường, giữ [Chorus] và dòng trống', () {
    final plain = parseLrc('[ar:X]\n[Chorus]\na\n\nb\n');
    expect(plain.isSynced, isFalse);
    expect(plain.lines.map((l) => l.text), ['[Chorus]', 'a', '', 'b']);
    expect(parseLrc('[00:00.00]a\n[00:00.00]b').isSynced, isFalse);
    expect(parseLrc('').isBlank, isTrue);
  });
}
