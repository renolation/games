import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/utils/formatters.dart';

void main() {
  test('formatThousands chấm mỗi ba chữ số', () {
    expect(formatThousands(0), '0');
    expect(formatThousands(999), '999');
    expect(formatThousands(1234567), '1.234.567');
    expect(formatThousands(-1800), '-1.800');
  });

  test('formatCompact đổi sang vạn và làm tròn xuống', () {
    expect(formatCompact(9999), '9.999');
    expect(formatCompact(10000), '1 vạn');
    expect(formatCompact(10999), '1 vạn');
    expect(formatCompact(11000), '1,1 vạn');
    expect(formatCompact(346000), '34,6 vạn');
    expect(formatCompact(9999999), '999,9 vạn');
    expect(formatCompact(12345678), '1.234 vạn');
  });

  test('formatCountdown luôn đủ giờ phút giây', () {
    expect(
      formatCountdown(const Duration(hours: 3, minutes: 20, seconds: 31)),
      '03:20:31',
    );
    expect(formatCountdown(const Duration(hours: 30)), '30:00:00');
    expect(formatCountdown(const Duration(seconds: -5)), '00:00:00');
  });
}
