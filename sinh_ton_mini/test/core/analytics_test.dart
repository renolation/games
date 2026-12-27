import 'dart:io';

import 'package:sinh_ton_mini/core/analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mọi event mang tên app survival', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:name=".SurvivalApplication"'));
    expect(
      File(
        'android/app/src/main/kotlin/com/renolation/sinhton/SurvivalApplication.kt',
      ).readAsStringSync(),
      contains('put("app", "survival")'),
    );
  });

  test('không gửi thống kê khi debug và test', () {
    expect(Analytics.isEnabled, isFalse);
    expect(Analytics.screenObservers(), isEmpty);
  });
}
