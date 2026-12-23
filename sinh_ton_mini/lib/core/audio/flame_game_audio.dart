import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import 'game_audio.dart';

class FlameGameAudio implements GameAudio {
  static const _musicFile = 'music.wav';
  static const _musicVolume = 0.35;
  static const _effects = {
    SoundEffect.shoot: (file: 'shoot.wav', volume: 0.25, voices: 3),
    SoundEffect.kill: (file: 'kill.wav', volume: 0.45, voices: 3),
    SoundEffect.pickup: (file: 'pickup.wav', volume: 0.35, voices: 3),
    SoundEffect.levelUp: (file: 'level_up.wav', volume: 0.7, voices: 1),
    SoundEffect.hurt: (file: 'hurt.wav', volume: 0.7, voices: 2),
    SoundEffect.defeat: (file: 'defeat.wav', volume: 0.7, voices: 1),
    SoundEffect.victory: (file: 'victory.wav', volume: 0.7, voices: 1),
  };

  /// Nhiều sự kiện cùng loại trong một khoảnh khắc chỉ phát một tiếng.
  static const _minGap = Duration(milliseconds: 60);

  /// Trộn với nhạc người chơi đang nghe; trên iOS còn tuân theo nút gạt im lặng.
  static AudioContext get _context => AudioContext(
    android: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
        .buildAndroid(),
    iOS: AudioContextConfig(respectSilence: true).buildIOS(),
  );

  final _pools = <SoundEffect, AudioPool>{};
  final _lastPlayed = <SoundEffect, Duration>{};
  final _clock = Stopwatch()..start();
  bool _isReady = false;
  bool _isMusicWanted = false;
  bool _isMusicStarted = false;

  @override
  Future<void> load() async {
    try {
      final context = _context;
      await FlameAudio.bgm.initialize(audioContext: context);
      _isReady = true;
      if (_isMusicWanted) _syncMusic();
      for (final MapEntry(key: effect, value: sound) in _effects.entries) {
        _pools[effect] = await FlameAudio.createPool(
          sound.file,
          minPlayers: sound.voices,
          maxPlayers: sound.voices,
          audioContext: context,
        );
      }
    } on Object catch (error) {
      debugPrint('Audio unavailable: $error');
    }
  }

  @override
  void play(SoundEffect effect) {
    final pool = _pools[effect];
    final now = _clock.elapsed;
    final last = _lastPlayed[effect];
    if (pool == null || (last != null && now - last < _minGap)) return;
    _lastPlayed[effect] = now;
    unawaited(_guard(() => pool.start(volume: _effects[effect]!.volume)));
  }

  @override
  void setMusicPlaying({required bool playing}) {
    if (playing == _isMusicWanted) return;
    _isMusicWanted = playing;
    // Chưa cấu hình xong phiên âm thanh thì [load] sẽ bật nhạc sau.
    if (_isReady) _syncMusic();
  }

  void _syncMusic() {
    unawaited(
      _guard(() async {
        if (!_isMusicWanted) return FlameAudio.bgm.pause();
        if (_isMusicStarted) return FlameAudio.bgm.resume();
        _isMusicStarted = true;
        await FlameAudio.bgm.play(_musicFile, volume: _musicVolume);
        // Có thể đã bị tắt trong lúc tải.
        if (!_isMusicWanted) await FlameAudio.bgm.pause();
      }),
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      debugPrint('Audio error: $error');
    }
  }
}
