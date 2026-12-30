import 'package:flame_audio/flame_audio.dart';

/// Vài máy phát dùng xoay vòng cho một tiếng. Không dùng `AudioPool` vì máy phát
/// của nó hỏi vị trí ở mỗi khung hình; lỡ tin "đã phát xong" thì hỏi mãi, làm
/// máy vẽ lại liên tục cả khi màn hình đứng yên.
class SoundVoices {
  SoundVoices._(this._players);

  static Future<SoundVoices> load(
    String file, {
    required int count,
    required double volume,
    required AudioContext context,
  }) async {
    final players = <AudioPlayer>[];
    for (var i = 0; i < count; i++) {
      final player = AudioPlayer()
        ..audioCache = FlameAudio.audioCache
        ..positionUpdater = null;
      await player.setAudioContext(context);
      // Giữ tiếng đã nạp để lần sau phát ngay.
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(file));
      await player.setVolume(volume);
      players.add(player);
    }
    return SoundVoices._(players);
  }

  final List<AudioPlayer> _players;
  int _next = 0;
  AudioPlayer? _latest;

  /// Hết máy phát rảnh thì tiếng cũ nhất nhường chỗ.
  Future<void> play() async {
    final player = _latest = _players[_next];
    _next = (_next + 1) % _players.length;
    if (player.state == PlayerState.playing) await player.stop();
    await player.resume();
  }

  Future<void> stop() async => _latest?.stop();
}
