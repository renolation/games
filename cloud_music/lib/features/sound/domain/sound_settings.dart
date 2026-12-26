import 'dart:math';

import 'equalizer.dart';

/// Máy này chỉnh được những gì.
class SoundCapabilities {
  const SoundCapabilities({
    this.equalizer,
    this.canBoost = false,
    this.canSkipSilence = false,
    this.canUseHighResolution = false,
  });

  static const none = SoundCapabilities();

  /// App tự làm hết, không nhờ hiệu ứng của Android, nên máy nào cũng có đủ.
  static const android = SoundCapabilities(
    equalizer: EqualizerLayout.tenBands,
    canBoost: true,
    canSkipSilence: true,
    canUseHighResolution: true,
  );

  /// Null khi app chưa có bộ chỉnh âm trên hệ điều hành này.
  final EqualizerLayout? equalizer;
  final bool canBoost;
  final bool canSkipSilence;
  final bool canUseHighResolution;
}

class SoundSettings {
  const SoundSettings({
    this.isEqualizerOn = false,
    this.preset = EqualizerPreset.flat,
    this.customCurve = EqualizerCurve.flat,
    this.boostDb = 0,
    this.evenOut = false,
    this.skipSilence = false,
    this.highResolution = false,
    this.preventClipping = true,
    this.profileName,
  });

  /// Mức tăng cao nhất. Quá mức này thì tiếng dễ vỡ và hại tai.
  static const maxBoostDb = 10;

  final bool isEqualizerOn;
  final EqualizerPreset preset;
  final EqualizerCurve customCurve;
  final int boostDb;

  /// Làm đều âm lượng giữa các bài.
  final bool evenOut;
  final bool skipSilence;

  /// Gửi đủ 24-bit ra ngoài. Bộ chỉnh âm và tăng âm lượng vẫn chạy; bỏ khoảng
  /// lặng và tốc độ phát thì không dùng được, cài đặt của chúng vẫn giữ.
  final bool highResolution;

  /// Hạ cả bài xuống đúng bằng chỗ được nâng nhiều nhất, để không vỡ tiếng.
  final bool preventClipping;

  /// Tên của `HeadphoneProfile` đang dùng.
  final String? profileName;

  EqualizerCurve get curve =>
      preset == EqualizerPreset.custom ? customCurve : preset.curve;

  SoundSettings copyWith({
    bool? isEqualizerOn,
    EqualizerPreset? preset,
    EqualizerCurve? customCurve,
    int? boostDb,
    bool? evenOut,
    bool? skipSilence,
    bool? highResolution,
    bool? preventClipping,
    String? Function()? profileName,
  }) => SoundSettings(
    isEqualizerOn: isEqualizerOn ?? this.isEqualizerOn,
    preset: preset ?? this.preset,
    customCurve: customCurve ?? this.customCurve,
    boostDb: boostDb ?? this.boostDb,
    evenOut: evenOut ?? this.evenOut,
    skipSilence: skipSilence ?? this.skipSilence,
    highResolution: highResolution ?? this.highResolution,
    preventClipping: preventClipping ?? this.preventClipping,
    profileName: profileName == null ? this.profileName : profileName(),
  );
}

/// Âm lượng để bài có ReplayGain [gain] nghe ngang các bài khác. Chỉ hạ xuống,
/// không nâng lên: nâng lên thì đỉnh của bài bị cắt và tiếng vỡ. Bài không có
/// số liệu thì để nguyên.
double volumeForGain(double? gain) =>
    gain == null || gain >= 0 ? 1 : pow(10, gain / 20).toDouble();
