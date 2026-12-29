import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/time/elapsed.dart';
import 'package:tam_quoc/core/time/game_day.dart';

void main() {
  group('GameDay', () {
    test('đổi ngày đúng lúc 0 giờ', () {
      final late = GameDay.of(DateTime(2026, 12, 31, 23, 59, 59));
      final early = GameDay.of(DateTime(2027));
      expect(early.daysSince(late), 1);
      expect(early.isAfter(late), isTrue);
      expect(GameDay.of(DateTime(2026, 12, 31)), late);
    });

    test('tuần mới bắt đầu từ thứ Hai', () {
      final sunday = GameDay.of(DateTime(2027, 1, 3, 23));
      final monday = GameDay.of(DateTime(2027, 1, 4));
      final nextSunday = GameDay.of(DateTime(2027, 1, 10));
      expect(monday.week, sunday.week + 1);
      expect(nextSunday.week, monday.week);
    });

    test('đọc lại được từ số đã lưu', () {
      final day = GameDay.of(DateTime(2026, 12, 29));
      expect(GameDay(day.number), day);
    });
  });

  group('elapsedSince', () {
    final start = DateTime(2026, 12, 29, 8);
    const cap = Duration(hours: 8);
    Duration after(Duration gap) =>
        elapsedSince(start, now: start.add(gap), cap: cap);

    test('tính đúng khoảng đã trôi và dừng ở mức trần', () {
      expect(after(const Duration(hours: 3)), const Duration(hours: 3));
      expect(after(cap), cap);
      expect(after(const Duration(days: 2)), cap);
    });

    test('giờ máy chạy lùi thì là 0', () {
      expect(after(const Duration(days: -3)), Duration.zero);
    });
  });
}
