import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/boss_pattern.dart';

void main() {
  test('shoots every 3 s, aims every 6 s and slams 1 s later', () {
    final pattern = BossPattern();
    final shots = <double>[];
    final aims = <double>[];
    final slams = <double>[];
    // Bước 1/4 giây cộng dồn chính xác trong số nhị phân.
    for (var i = 1; i <= 52; i++) {
      final actions = pattern.update(0.25);
      if (actions.shoots) shots.add(i / 4);
      if (actions.aims) aims.add(i / 4);
      if (actions.slams) slams.add(i / 4);
    }
    expect(shots, [3, 6, 9, 12]);
    expect(aims, [6, 12]);
    expect(slams, [7, 13]);
  });

  test('progress runs from 0 to 1 during the warning only', () {
    final pattern = BossPattern()..update(5.75);
    expect(pattern.aimProgress, isNull);
    pattern.update(0.25);
    expect(pattern.aimProgress, 0);
    pattern.update(0.5);
    expect(pattern.aimProgress, 0.5);
    pattern.update(0.5);
    expect(pattern.aimProgress, isNull);
  });

  test('a cancelled jump never slams and the next one keeps its time', () {
    final pattern = BossPattern()
      ..update(6)
      ..update(0.5)
      ..cancelJump();
    expect(pattern.aimProgress, isNull);
    expect(pattern.update(0.5).slams, isFalse);
    expect(pattern.update(4.75).aims, isFalse);
    expect(pattern.update(0.25).aims, isTrue);
  });

  test('reset starts the rhythm over', () {
    final pattern = BossPattern()
      ..update(6)
      ..reset();
    expect(pattern.aimProgress, isNull);
    expect(pattern.update(2.9).shoots, isFalse);
  });
}
