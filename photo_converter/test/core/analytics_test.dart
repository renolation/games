import 'dart:io';

import 'package:photo_converter/core/analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every event carries the app name converter', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:name=".ConverterApplication"'));
    expect(
      File(
        'android/app/src/main/kotlin/com/renolation/converter/ConverterApplication.kt',
      ).readAsStringSync(),
      contains('put("app", "converter")'),
    );
  });

  test('no statistics from debug builds and tests', () {
    expect(Analytics.isEnabled, isFalse);
    expect(Analytics.screenObservers(), isEmpty);
  });
}
