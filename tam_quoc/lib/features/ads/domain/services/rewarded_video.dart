enum VideoResult {
  /// Đã xem đủ, quà đã trao.
  earned,

  /// Đóng sớm.
  dismissed,

  /// Mất mạng, chưa có quảng cáo hoặc lỗi.
  unavailable,
}

/// Video có thưởng do người chơi tự bấm. Các hàm không ném lỗi và luôn kết
/// thúc, kể cả khi mất mạng.
abstract interface class RewardedVideo {
  /// Hỏi quyền riêng tư nếu cần rồi tải sẵn một video.
  Future<void> prepare();

  /// Hiện video, đợi tải nếu chưa xong. [onEarned] được gọi nhiều nhất một lần,
  /// ngay khi xem đủ, để tắt app lúc video chưa đóng cũng không mất quà.
  Future<VideoResult> show({required void Function() onEarned});

  /// Nơi người chơi ở phải có lối đổi lựa chọn quyền riêng tư.
  bool get needsPrivacyOptions;
  Future<void> showPrivacyOptions();
}
