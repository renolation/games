import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import 'game_audio.dart';

class FlameGameAudio implements GameAudio {
  static const _effects = {
    SoundEffect.tap: (file: 'tap.wav', volume: 0.35, voices: 2),
    SoundEffect.reward: (file: 'reward.wav', volume: 0.6, voices: 2),
    SoundEffect.levelUp: (file: 'level_up.wav', volume: 0.7, voices: 1),
    SoundEffect.victory: (file: 'victory.wav', volume: 0.8, voices: 1),
    SoundEffect.defeat: (file: 'defeat.wav', volume: 0.7, voices: 1),
    SoundEffect.hit: (file: 'hit.wav', volume: 0.55, voices: 3),
    SoundEffect.cast: (file: 'cast.wav', volume: 0.55, voices: 2),
    SoundEffect.quanVuSlash: (
      file: 'quan_vu_slash.m4a',
      volume: 0.8,
      voices: 1,
    ),
    SoundEffect.quanVuFilm: (file: 'quan_vu_film.m4a', volume: 1.0, voices: 1),
    SoundEffect.quanVuUltimate: (
      file: 'quan_vu_ultimate.m4a',
      volume: 1.0,
      voices: 1,
    ),
  };

  static const _music = {
    MusicTrack.town: (file: 'music_town.wav', volume: 0.35),
    MusicTrack.battle: (file: 'music_battle.wav', volume: 0.3),
  };

  /// Nhiều sự kiện cùng loại trong một khoảnh khắc chỉ phát một tiếng.
  static const _minGap = Duration(milliseconds: 60);

  /// Dài hơn mọi tiếng. Máy bận thì `AudioPool` có thể lỡ mất tin "đã phát
  /// xong", khi đó máy phát bị giữ mãi và màn hình vẽ lại liên tục; quá giờ này
  /// thì tự trả lại. Tiếng đã xong rồi thì lệnh dừng không làm gì.
  static const _longest = Duration(seconds: 10);

  /// Trộn với nhạc người chơi đang nghe; trên iOS còn tuân theo nút gạt im lặng.
  static AudioContext get _context => AudioContext(
    android: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
        .buildAndroid(),
    iOS: AudioContextConfig(respectSilence: true).buildIOS(),
  );

  final _pools = <SoundEffect, AudioPool>{};
  final _stops = <SoundEffect, StopFunction>{};
  final _lastPlayed = <SoundEffect, Duration>{};
  final _clock = Stopwatch()..start();
  bool _isEnabled = true;
  bool _isMusicOn = true;
  bool _isReady = false;
  MusicTrack? _track;
  MusicTrack? _playing;

  /// Các lệnh đổi nhạc chạy lần lượt, để bấm nhanh không làm hai bài chồng nhau.
  Future<void> _musicQueue = Future.value();

  @override
  Future<void> load() async {
    try {
      final context = _context;
      for (final MapEntry(key: effect, value: sound) in _effects.entries) {
        _pools[effect] = await FlameAudio.createPool(
          sound.file,
          minPlayers: sound.voices,
          maxPlayers: sound.voices,
          audioContext: context,
        );
      }
      // Mặc định gói hỏi vị trí bài nhạc ở mỗi khung hình, làm máy phải vẽ liên
      // tục cả khi màn hình đứng yên.
      FlameAudio.bgm.audioPlayer.positionUpdater = null;
      // Tự tạm dừng khi app bị ẩn và phát tiếp khi mở lại.
      await FlameAudio.bgm.initialize(audioContext: context);
      _isReady = true;
      _updateMusic();
    } on Object catch (error) {
      debugPrint('Audio unavailable: $error');
    }
  }

  @override
  void play(SoundEffect effect) {
    final pool = _pools[effect];
    if (!_isEnabled || pool == null) return;
    final now = _clock.elapsed;
    final last = _lastPlayed[effect];
    if (last != null && now - last < _minGap) return;
    _lastPlayed[effect] = now;
    unawaited(_start(effect, pool));
  }

  @override
  void playMusic(MusicTrack track) {
    _track = track;
    _updateMusic();
  }

  @override
  void setMusicEnabled({required bool enabled}) {
    _isMusicOn = enabled;
    _updateMusic();
  }

  void _updateMusic() {
    if (!_isReady) return;
    _musicQueue = _musicQueue.then((_) => _guard(_syncMusic()));
  }

  Future<void> _syncMusic() async {
    final wanted = _isMusicOn ? _track : null;
    if (wanted == _playing) return;
    _playing = wanted;
    if (wanted == null) return FlameAudio.bgm.stop();
    final music = _music[wanted]!;
    await FlameAudio.bgm.play(music.file, volume: music.volume);
  }

  @override
  void setEffectsEnabled({required bool enabled}) => _isEnabled = enabled;

  @override
  void stop(SoundEffect effect) {
    final stop = _stops.remove(effect);
    if (stop != null) unawaited(_guard(stop()));
  }

  Future<void> _start(SoundEffect effect, AudioPool pool) => _guard(() async {
    final stop = await pool.start(volume: _effects[effect]!.volume);
    _stops[effect] = stop;
    Timer(_longest, () => unawaited(_guard(stop())));
  }());

  Future<void> _guard(Future<void> action) async {
    try {
      await action;
    } on Object catch (error) {
      debugPrint('Audio error: $error');
    }
  }
}
