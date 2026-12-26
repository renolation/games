import 'package:flutter/services.dart';

/// ID của ba vị trí quảng cáo. Bản build quyết định dùng ID thử nghiệm hay ID
/// thật (`android/app/build.gradle.kts`, `ios/Flutter/AdIds.xcconfig`), nên mã
/// Dart không chứa ID nào.
class AdUnitIds {
  const AdUnitIds({
    required this.banner,
    required this.interstitial,
    required this.rewarded,
    required this.appOpen,
  });

  /// Báo lỗi khi thiếu hoặc sai dạng, để không tải quảng cáo bằng ID hỏng.
  factory AdUnitIds.parse(Map<String, Object?>? values) {
    String read(String key) {
      final id = values?[key];
      if (id is String && _format.hasMatch(id)) return id;
      throw FormatException('Ad unit ID "$key" is missing or malformed');
    }

    return AdUnitIds(
      banner: read('banner'),
      interstitial: read('interstitial'),
      rewarded: read('rewarded'),
      appOpen: read('appOpen'),
    );
  }

  static final _format = RegExp(r'^ca-app-pub-\d{16}/\d{10}$');
  static const _channel = MethodChannel('sinh_ton_mini/ad_unit_ids');

  static Future<AdUnitIds> load() async =>
      AdUnitIds.parse(await _channel.invokeMapMethod<String, Object?>('load'));

  final String banner;
  final String interstitial;
  final String rewarded;
  final String appOpen;
}
