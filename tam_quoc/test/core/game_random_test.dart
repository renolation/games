import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/random/game_random.dart';

void main() {
  // Số mẫu in ra từ rnd() của docs/goc/so-lieu/luat.js.
  const samples = {
    7: [
      0.23878083983436227,
      0.9134932646993548,
      0.6124916663393378,
      0.9269814591389149,
    ],
    1: [
      0.23645552527159452,
      0.3692706737201661,
      0.5042420323006809,
      0.7048832636792213,
    ],
    4294967295: [
      0.2356804204173386,
      0.18786314339376986,
      0.13482548762112856,
      0.6308505318593234,
    ],
  };

  test('cho cùng dãy số với bản JS', () {
    for (final MapEntry(key: seed, value: expected) in samples.entries) {
      final random = GameRandom(seed);
      expect([for (final _ in expected) random.nextDouble()], expected);
    }
  });

  test('nextInt nằm trong khoảng và trải đều', () {
    final random = GameRandom(42);
    final counts = List.filled(6, 0);
    for (var i = 0; i < 60000; i++) {
      counts[random.nextInt(6)]++;
    }
    for (final count in counts) {
      expect(count, closeTo(10000, 500));
    }
  });

  test('nextInt từ chối giới hạn không dương', () {
    expect(() => GameRandom(1).nextInt(0), throwsRangeError);
  });
}
