import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/drawing/game_icon.dart';
import 'package:tam_quoc/core/drawing/svg_path.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';

void main() {
  test('mọi biểu tượng đều vẽ được', () {
    for (final icon in GameIcon.values) {
      expect(
        () => icon.paint(Canvas(PictureRecorder()), 48),
        returnsNormally,
        reason: icon.name,
      );
    }
  });

  test('mọi tài nguyên đều có biểu tượng', () {
    final icons = {
      for (final resource in GameResource.values) GameIcon.of(resource),
    };
    expect(icons, hasLength(GameResource.values.length));
  });

  test('lệnh path lạ báo lỗi rõ ràng', () {
    expect(() => parseSvgPath('M0 0A1 1'), throwsFormatException);
  });
}
