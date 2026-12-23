import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/utils/formatters.dart';

void main() {
  test('formatClock pads seconds', () {
    expect(formatClock(0), '0:00');
    expect(formatClock(59), '0:59');
    expect(formatClock(130), '2:10');
    expect(formatClock(180), '3:00');
  });

  test('formatThousands groups digits with dots', () {
    expect(formatThousands(0), '0');
    expect(formatThousands(999), '999');
    expect(formatThousands(1800), '1.800');
    expect(formatThousands(1234567), '1.234.567');
  });
}
