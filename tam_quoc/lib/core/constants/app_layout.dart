/// Kích thước thiết kế, theo canvas 390 x 844.
abstract final class AppLayout {
  static const width = 390.0;

  /// Máy thấp hơn mức này (tính theo bề ngang 390) thì cả khung thu nhỏ lại,
  /// thay vì để các khối đè lên nhau.
  static const minHeight = 720.0;

  static const minTapSize = 44.0;

  /// Bố cục cố định nên chỉ nhận cỡ chữ hệ thống tới mức này.
  static const maxTextScale = 1.15;
}
