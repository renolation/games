import 'dart:io';

import 'package:cloud_music/core/analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mọi event mang tên app music', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:name=".MusicApplication"'));
    expect(
      File(
        'android/app/src/main/kotlin/com/renolation/music/MusicApplication.kt',
      ).readAsStringSync(),
      contains('put("app", "music")'),
    );
  });

  test('không gửi thống kê khi debug và test', () {
    expect(Analytics.isEnabled, isFalse);
    expect(Analytics.screenObservers(), isEmpty);
  });
}
