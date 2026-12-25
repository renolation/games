import '../../../core/audio/game_audio.dart';
import 'repositories/settings_repository.dart';

/// Âm thanh và rung khi chơi, theo cài đặt của người chơi.
class GameFeedback {
  GameFeedback({
    required this._audio,
    required this._settings,
    required this._vibrate,
  });

  final GameAudio _audio;
  final SettingsRepository _settings;
  final void Function() _vibrate;

  void play(SoundEffect effect) {
    if (_settings.current.sound) _audio.play(effect);
  }

  void vibrate() {
    if (_settings.current.vibration) _vibrate();
  }

  /// Có vẽ số sát thương bay lên khi trúng quái không.
  bool get showDamageNumbers => _settings.current.damageNumbers;
}
