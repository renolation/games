import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the ads app id sits in <application>, else the app stops at launch',
    () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final outsideActivities = manifest.replaceAll(
        RegExp('<activity.*?</activity>', dotAll: true),
        '',
      );
      expect(
        outsideActivities,
        contains('com.google.android.gms.ads.APPLICATION_ID'),
      );
      // Google's sample app, until the owner asks for the real one.
      expect(outsideActivities, contains('ca-app-pub-3940256099942544~'));
    },
  );

  test('the release build keeps what WorkManager opens by reflection', () {
    expect(
      File('android/app/build.gradle.kts').readAsStringSync(),
      contains('proguardFiles("proguard-rules.pro")'),
    );
    expect(
      File('android/app/proguard-rules.pro').readAsStringSync(),
      contains('extends androidx.room.RoomDatabase { <init>(); }'),
    );
  });
}
