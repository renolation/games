import 'package:just_audio/just_audio.dart';

import '../../sound/domain/sound_output.dart';
import '../../sound/domain/sound_settings.dart';

/// Bộ chỉnh âm của Android gắn vào một `AudioPlayer`. just_audio chỉ nhận danh
/// sách này lúc tạo bộ phát, nên chỉ đưa vào thứ máy chắc chắn có.
class JustAudioEffects {
  JustAudioEffects._(this._equalizer, this._enhancer) {
    final equalizer = _equalizer;
    if (equalizer == null) return;
    // Chỉ biết các dải sau khi mở bài đầu tiên.
    equalizer.parameters.then((parameters) {
      _bands = parameters.bands;
      return reapply();
    });
  }

  static JustAudioEffects? of(SoundCapabilities sound) =>
      sound.equalizer == null && !sound.canBoost
      ? null
      : JustAudioEffects._(
          sound.equalizer == null ? null : AndroidEqualizer(),
          sound.canBoost ? AndroidLoudnessEnhancer() : null,
        );

  final AndroidEqualizer? _equalizer;
  final AndroidLoudnessEnhancer? _enhancer;
  List<AndroidEqualizerBand>? _bands;
  SoundProfile _profile = const SoundProfile();

  late final pipeline = AudioPipeline(
    androidAudioEffects: [?_equalizer, ?_enhancer],
  );

  Future<void> apply(SoundProfile profile) {
    _profile = profile;
    return reapply();
  }

  Future<void> reapply() async {
    final profile = _profile;
    try {
      final (gains, bands) = (profile.bandGains, _bands);
      final isOn = gains != null && bands != null;
      if (isOn) {
        // Đặt mức trước rồi mới bật: mức có sẵn của máy không phải đường phẳng.
        for (var i = 0; i < bands.length && i < gains.length; i++) {
          await bands[i].setGain(gains[i]);
        }
      }
      if (!identical(profile, _profile)) return;
      await _equalizer?.setEnabled(isOn);
      await _enhancer?.setTargetGain(profile.boostDb.toDouble());
      await _enhancer?.setEnabled(profile.boostDb > 0);
    } on Object {
      // Chỉnh tiếng không được thì nhạc vẫn phải phát.
    }
  }
}
