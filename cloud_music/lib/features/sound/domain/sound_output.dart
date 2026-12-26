/// Những gì bộ phát cần áp dụng ngay lúc này.
class SoundProfile {
  const SoundProfile({
    this.bandGains,
    this.boostDb = 0,
    this.volume = 1,
    this.skipSilence = false,
    this.highResolution = false,
  });

  /// Null là tắt bộ chỉnh âm: tiếng đi thẳng, không bị đụng vào.
  final List<double>? bandGains;
  final int boostDb;

  /// Từ 0 tới 1.
  final double volume;
  final bool skipSilence;

  /// Xem `SoundSettings.highResolution`.
  final bool highResolution;
}

abstract interface class SoundOutput {
  /// Không bao giờ ném lỗi: chỉnh tiếng hỏng thì nhạc vẫn phải phát.
  Future<void> applySound(SoundProfile profile);

  /// Máy không nhận tiếng 24-bit; bộ phát đã tự về kiểu thường.
  Stream<void> get highResolutionRefusals;
}
