import 'package:flutter/foundation.dart';

/// ID thử nghiệm công khai của Google. Không commit ID thật vào đây.
abstract final class AdUnitIds {
  static bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get rewarded => _isIos
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';

  static String get interstitial => _isIos
      ? 'ca-app-pub-3940256099942544/4411468910'
      : 'ca-app-pub-3940256099942544/1033173712';

  static String get banner => _isIos
      ? 'ca-app-pub-3940256099942544/2934735716'
      : 'ca-app-pub-3940256099942544/6300978111';
}
