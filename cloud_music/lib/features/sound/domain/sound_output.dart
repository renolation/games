import 'equalizer_filter.dart';

/// Những gì bộ phát cần áp dụng ngay lúc này.
class SoundProfile {
  const SoundProfile({
    this.filters = const [],
    this.preampDb = 0,
    this.boostDb = 0,
    this.volume = 1,
    this.skipSilence = false,
    this.highResolution = false,
  });

  /// Trống, [preampDb] và [boostDb] bằng 0 thì tiếng đi thẳng, không bị đụng
  /// vào.
  final List<EqualizerFilter> filters;

  /// Mức hạ trước khi chỉnh âm. Null là tự tính cho vừa đủ không vỡ tiếng.
  final double? preampDb;

  /// Tăng cả bài sau khi chỉnh âm. Chỗ nào sắp vỡ tiếng thì tự được hạ bớt.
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
