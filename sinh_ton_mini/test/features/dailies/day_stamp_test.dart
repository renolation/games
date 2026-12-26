import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/domain/day_stamp.dart';

void main() {
  test('cùng một ngày lịch cho cùng một số dù khác giờ', () {
    expect(
      epochDay(DateTime(2026, 12, 26, 0, 0)),
      epochDay(DateTime(2026, 12, 26, 23, 59)),
    );
  });

  test('ngày kế tiếp lớn hơn đúng 1', () {
    expect(
      epochDay(DateTime(2026, 12, 27)) - epochDay(DateTime(2026, 12, 26)),
      1,
    );
  });

  test('qua tháng và qua năm vẫn liền nhau', () {
    expect(
      epochDay(DateTime(2027, 1, 1)) - epochDay(DateTime(2026, 12, 31)),
      1,
    );
  });
}
