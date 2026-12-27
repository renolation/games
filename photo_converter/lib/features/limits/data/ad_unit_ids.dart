import 'dart:io';

/// Google's public test units. They never earn money, and real ones must not
/// be committed.
/// https://developers.google.com/admob/flutter/rewarded
abstract final class AdUnitIds {
  static String get rewarded => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';
}
