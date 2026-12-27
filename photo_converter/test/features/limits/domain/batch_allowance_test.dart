import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/limits/domain/batch_allowance.dart';

void main() {
  // photos, points, unlimited, allowed, usesPoints, missing
  const cases = [
    (1, 0, false, 1, false, 0),
    (5, 0, false, 5, false, 0),
    (5, 10, false, 5, false, 0),
    (6, 0, false, 5, false, 6),
    (6, 5, false, 5, false, 1),
    (6, 6, false, 6, true, 0),
    (24, 0, false, 5, false, 24),
    (24, 10, false, 10, true, 14),
    (24, 23, false, 23, true, 1),
    (24, 24, false, 24, true, 0),
    (24, 100, false, 24, true, 0),
    (200, 0, true, 200, false, 0),
    (200, 50, true, 200, false, 0),
  ];
  for (final (photos, points, unlimited, allowed, uses, missing) in cases) {
    test('$photos photos, $points points, unlimited $unlimited', () {
      final a = BatchAllowance.of(
        photos: photos,
        points: points,
        unlimited: unlimited,
      );
      expect(a.allowed, allowed);
      expect(a.usesPoints, uses);
      expect(a.missingPoints, missing);
      expect(a.isComplete, allowed == photos);
    });
  }

  test('points never go below zero when every allowed photo is charged', () {
    for (var photos = 1; photos < 40; photos++) {
      for (var points = 0; points < 40; points++) {
        final a = BatchAllowance.of(
          photos: photos,
          points: points,
          unlimited: false,
        );
        if (a.usesPoints) expect(a.allowed, lessThanOrEqualTo(points));
      }
    }
  });
}
