import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Anonymous usage statistics through PostHog: app opens and screen names.
///
/// Nothing about the photos is sent. `ConverterApplication.kt` adds the name of
/// the app (the property `app`) to every event.
abstract final class Analytics {
  // A public key: it can send events, not read data.
  static const _projectToken =
      'phc_jZyL7wTTYqSalHm0D9i89Mzu7fa6Tnx7IYjns7aPZW1';
  static const _host = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://us.i.posthog.com',
  );

  /// Off in debug builds and tests, so that the numbers are of real users only.
  /// Off on iOS, which is not released and does not add the name of the app.
  static final isEnabled =
      !kDebugMode && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> start() async {
    if (!isEnabled) return;
    try {
      await Posthog().setup(
        PostHogConfig(_projectToken)
          ..host = _host
          ..personProfiles = PostHogPersonProfiles.never
          ..disableGeoIp = true
          ..preloadFeatureFlags = false
          ..sendFeatureFlagEvent = false
          ..surveys = false
          ..capturePushNotificationSubscriptions = false
          ..capturePushNotificationOpened = false,
      );
    } on Object catch (error) {
      // The app has to work without statistics too.
      debugPrint('Analytics unavailable: $error');
    }
  }

  /// Records screen names; these are the constants of `AppRoutes`, without
  /// arguments.
  static List<NavigatorObserver> screenObservers() => [
    if (isEnabled) PosthogObserver(),
  ];
}
