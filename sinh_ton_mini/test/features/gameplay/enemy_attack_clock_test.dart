import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/enemy_attack_clock.dart';

void main() {
  late EnemyAttackClock clock;
  setUp(() => clock = EnemyAttackClock()..reset(firstDelay: 1));

  bool tick(double dt, {bool canFire = true}) =>
      clock.update(dt, interval: 3, canFire: canFire);

  test('waits, winds up for 0.4s, then fires once', () {
    expect(tick(0.9), isFalse);
    expect(clock.isWindingUp, isFalse);
    expect(tick(0.1), isFalse);
    expect(clock.isWindingUp, isTrue);
    expect(tick(0.39), isFalse);
    expect(tick(0.02), isTrue);
    expect(clock.isWindingUp, isFalse);
    expect(tick(0.01), isFalse);
  });

  test('the interval is measured from shot to shot', () {
    const frame = 1 / 60;
    final shots = <double>[];
    for (var i = 1; i <= 60 * 8; i++) {
      if (tick(frame)) shots.add(i * frame);
    }
    expect(shots, hasLength(3));
    expect(shots[0], closeTo(1.4, 0.05));
    expect(shots[1] - shots[0], closeTo(3, 0.05));
    expect(shots[2] - shots[1], closeTo(3, 0.05));
  });

  test('does not wind up until it may fire', () {
    expect(tick(5, canFire: false), isFalse);
    expect(clock.isWindingUp, isFalse);
    tick(0.01);
    expect(clock.isWindingUp, isTrue);
  });

  test('a wind-up is dropped when it may no longer fire', () {
    tick(1);
    expect(tick(0.5, canFire: false), isFalse);
    expect(clock.isWindingUp, isFalse);
    // Thử lại ngay khi được phép, vẫn phải lấy đà lại từ đầu.
    expect(tick(0.01), isFalse);
    expect(clock.isWindingUp, isTrue);
    expect(tick(0.5), isTrue);
  });
}
