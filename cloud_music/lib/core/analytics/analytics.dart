import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Thống kê sử dụng ẩn danh qua PostHog: mở app và tên màn hình.
///
/// Không gửi nội dung của người dùng. Tên app (thuộc tính `app`) được gắn vào
/// mọi event ở `MusicApplication.kt`.
abstract final class Analytics {
  // Khóa công khai: chỉ gửi được event, không đọc được dữ liệu.
  static const _projectToken =
      'phc_jZyL7wTTYqSalHm0D9i89Mzu7fa6Tnx7IYjns7aPZW1';
  static const _host = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://us.i.posthog.com',
  );

  /// Tắt khi debug và test để số liệu chỉ có người dùng thật. iOS chưa phát
  /// hành và chưa gắn tên app, nên cũng tắt.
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
      // Thiếu thống kê thì app vẫn phải chạy.
      debugPrint('Analytics unavailable: $error');
    }
  }

  /// Ghi tên màn hình; tên là hằng trong `AppRoutes`, không kèm tham số nên
  /// không lộ tên bài, album hay thư mục. Mỗi `Navigator` cần danh sách riêng.
  static List<NavigatorObserver> screenObservers() => [
    if (isEnabled)
      PosthogObserver(
        // Màn đầu của mỗi tab do `openedTab` ghi: đổi tab không mở route mới.
        nameExtractor: (settings) =>
            settings.name == Navigator.defaultRouteName ? null : settings.name,
      ),
  ];

  static void openedTab(String name) {
    if (!isEnabled) return;
    Posthog().screen(screenName: 'tab/$name').ignore();
  }
}
