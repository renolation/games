import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/systems/spawn_position.dart';

void main() {
  const size = Balance.arenaSize;
  const radius = 26.0;
  final views = {
    'the middle': const Rect.fromLTWH(605, 378, 390, 844),
    'the top left corner': const Rect.fromLTWH(0, -160, 390, 844),
    'the bottom right corner': const Rect.fromLTWH(1210, 920, 390, 844),
    'a tablet': const Rect.fromLTWH(480, 378, 640, 844),
  };

  for (final MapEntry(key: name, value: view) in views.entries) {
    test('enemies appear off screen but inside the arena from $name', () {
      final random = Random(7);
      for (var i = 0; i < 500; i++) {
        final at = spawnPosition(random, view, radius);
        final body = Rect.fromCircle(center: at, radius: radius - 0.001);
        expect(body.overlaps(view), isFalse, reason: '$at');
        expect(at.dx, inInclusiveRange(radius, size - radius));
        expect(at.dy, inInclusiveRange(radius, size - radius));
      }
    });
  }
}
