import 'package:just_audio/just_audio.dart';

import '../../sound/domain/sound_settings.dart';

/// Phần tăng âm lượng của Android gắn vào một `AudioPlayer`. Bộ chỉnh âm thì app
/// tự làm, xem `ParametricEqualizer.java`; không dùng bộ của Android cùng lúc.
class JustAudioEffects {
  JustAudioEffects._();

  /// just_audio chỉ nhận hiệu ứng lúc tạo bộ phát, nên chỉ đưa vào thứ máy chắc
  /// chắn có.
  static JustAudioEffects? of(SoundCapabilities sound) =>
      sound.canBoost ? JustAudioEffects._() : null;

  final _enhancer = AndroidLoudnessEnhancer();
  int _boostDb = 0;

  late final pipeline = AudioPipeline(androidAudioEffects: [_enhancer]);

  Future<void> boost(int decibels) {
    _boostDb = decibels;
    return reapply();
  }

  Future<void> reapply() async {
    try {
      await _enhancer.setTargetGain(_boostDb.toDouble());
      await _enhancer.setEnabled(_boostDb > 0);
    } on Object {
      // Chỉnh tiếng không được thì nhạc vẫn phải phát.
    }
  }
}
