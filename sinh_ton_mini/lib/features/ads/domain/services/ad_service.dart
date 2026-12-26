import '../entities/ad_status.dart';

/// Lớp duy nhất được gọi SDK quảng cáo. Không quyết định khi nào được hiện;
/// việc đó thuộc `AdPolicy`.
abstract interface class AdService {
  AdStatus get status;
  Stream<AdStatus> get changes;

  /// Xin đồng ý rồi tải sẵn quảng cáo. Gọi lại được nếu lần trước thất bại,
  /// ví dụ vì mất mạng.
  Future<void> start();

  /// Hoàn tất khi quảng cáo đã đóng. Trả về false nếu không hiện được.
  /// [onEarned] được gọi khi người chơi đã xem đủ để nhận thưởng.
  Future<bool> showRewarded({required void Function() onEarned});

  /// Hoàn tất khi quảng cáo đã đóng. Trả về false ngay nếu chưa sẵn sàng.
  Future<bool> showInterstitial();

  /// Hoàn tất khi quảng cáo mở app đã đóng. Trả về false ngay nếu chưa sẵn sàng.
  Future<bool> showAppOpen();

  Future<void> showPrivacyOptions();
}
