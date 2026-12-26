import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../sound/domain/sound_output.dart';
import '../../sound/domain/sound_settings.dart';
import '../domain/audio_engine.dart';
import 'just_audio_effects.dart';

/// iOS mặc định đoán chỗ tua theo bitrate trung bình. FLAC có bitrate thay đổi
/// nên tiếng lệch với thời gian hiển thị hàng chục giây. Chỉ bật chính xác cho
/// file trong máy: với bài trên mạng, iOS phải tải hết phần đứng trước rồi mới
/// phát, mạng chậm thì chờ cả phút.
AudioSource audioSourceOf(Uri uri) => ProgressiveAudioSource(
  uri,
  options: ProgressiveAudioSourceOptions(
    darwinAssetOptions: DarwinAssetOptions(
      preferPreciseDurationAndTiming: uri.isScheme('file'),
    ),
  ),
);

/// Bản chuyển mã được gửi dần nên không có độ dài, và iOS báo là 0.
Duration? knownDuration(Duration? reported) =>
    reported == Duration.zero ? null : reported;

/// Như `AudioPlayer.position`, nhưng không ép vị trí về 0 khi độ dài là 0.
Duration positionOf(
  PlaybackEvent event, {
  required bool isPlaying,
  required double speed,
  required DateTime now,
}) {
  if (!isPlaying || event.processingState != ProcessingState.ready) {
    return event.updatePosition;
  }
  final position =
      event.updatePosition + now.difference(event.updateTime) * speed;
  final duration = knownDuration(event.duration);
  return duration != null && position > duration ? duration : position;
}

/// Mã `NSURLError` của các lỗi do đường truyền. Android gộp mọi lỗi nguồn vào
/// một mã nên ở đó không phân biệt được, `PlaybackController` tự hỏi server.
const _networkErrorCodes = {
  -1001, // hết giờ chờ
  -1003, // không tìm thấy máy chủ
  -1004, // không nối được
  -1005, // rớt kết nối
  -1006, // lỗi DNS
  -1009, // không có mạng
  -1018, // chưa bật chuyển vùng
  -1019, // đang gọi điện
  -1020, // không được dùng dữ liệu di động
};

EngineFailure failureOf(int? code) => _networkErrorCodes.contains(code)
    ? EngineFailure.network
    : EngineFailure.other;

class JustAudioEngine implements AudioEngine, SoundOutput {
  JustAudioEngine([SoundCapabilities sound = SoundCapabilities.none])
    : _canSkipSilence = sound.canSkipSilence {
    _attach(JustAudioEffects.of(sound));
  }

  void _attach(JustAudioEffects? effects) {
    _effects = effects;
    // Mặc định của just_audio: tự tạm dừng khi có cuộc gọi và khi rút tai nghe;
    // chỉ tự phát lại sau cuộc gọi, không phát lại khi cắm tai nghe.
    _player = AudioPlayer(audioPipeline: effects?.pipeline);
    _subscriptions
      ..add(
        _player.playerEventStream.listen((_) {
          _emitStatus();
          _checkForSilentFailure();
        }),
      )
      ..add(
        // Không dùng positionStream: nó im luôn khi độ dài là 0.
        Stream<void>.periodic(const Duration(milliseconds: 200)).listen((_) {
          if (_player.playing) _emitStatus();
        }),
      )
      ..add(_player.currentIndexStream.listen(_onIndex))
      ..add(_player.errorStream.listen((e) => _fail(e.code)))
      ..add(
        // Phiên âm thanh mới thì bộ chỉnh âm được tạo lại với mức của máy.
        _player.androidAudioSessionIdStream.distinct().listen(
          (_) => unawaited(_effects?.reapply()),
        ),
      );
  }

  late AudioPlayer _player;

  /// Null khi máy không có bộ chỉnh âm nào.
  JustAudioEffects? _effects;
  final bool _canSkipSilence;
  SoundProfile _sound = const SoundProfile();
  final _subscriptions = <StreamSubscription<Object?>>[];
  final _statuses = StreamController<EngineStatus>.broadcast();
  final _advanced = StreamController<void>.broadcast();
  final _failures = StreamController<EngineFailure>.broadcast();

  int _loadId = 0;
  int _index = 0;
  bool _isLoading = false;

  /// Đã mở được, nên rơi về idle nghĩa là có lỗi.
  bool _isOpen = false;
  bool _hasFailed = false;
  bool _shouldPlay = false;

  @override
  Stream<EngineStatus> get statuses => _statuses.stream;
  @override
  Stream<void> get advanced => _advanced.stream;
  @override
  Stream<EngineFailure> get failures => _failures.stream;

  @override
  EngineStatus get status => EngineStatus(
    phase: switch (_player.processingState) {
      ProcessingState.idle => EnginePhase.idle,
      ProcessingState.loading => EnginePhase.loading,
      ProcessingState.buffering => EnginePhase.buffering,
      ProcessingState.ready => EnginePhase.ready,
      ProcessingState.completed => EnginePhase.completed,
    },
    isPlaying: _player.playing,
    position: positionOf(
      _player.playbackEvent,
      isPlaying: _player.playing,
      speed: _player.speed,
      now: DateTime.now(),
    ),
    buffered: _player.bufferedPosition,
    duration: knownDuration(_player.duration),
  );

  @override
  Future<void> load(
    Uri source, {
    required Duration position,
    required bool play,
  }) async {
    final id = ++_loadId;
    _shouldPlay = play;
    _isLoading = true;
    _isOpen = false;
    _hasFailed = false;
    _index = 0;
    try {
      if (!play) await _player.pause();
      await _player.setAudioSources(
        [audioSourceOf(source)],
        initialIndex: 0,
        initialPosition: position,
      );
      if (id != _loadId) return;
      _isOpen = true;
      // Có thể người dùng đã bấm dừng trong lúc đang mở.
      if (_shouldPlay) _startPlaying();
    } on PlayerInterruptedException {
      // Đã có lệnh mở khác thay thế.
    } on PlayerException catch (error) {
      if (id == _loadId) _fail(error.code);
    } on Object {
      if (id != _loadId) return;
      if (_effects == null) return _fail();
      // Lỗi không phải của bài hát: có thể máy không gắn được bộ chỉnh âm.
      // Nhạc quan trọng hơn, nên bỏ chỉnh âm và mở lại.
      await _dropEffects();
      if (id == _loadId) return load(source, position: position, play: play);
    } finally {
      if (id == _loadId) _isLoading = false;
    }
  }

  Future<void> _dropEffects() async {
    final (old, speed) = (_player, _player.speed);
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _attach(null);
    unawaited(old.dispose().catchError((Object _) {}));
    await _player.setSpeed(speed);
    await applySound(_sound);
  }

  @override
  Future<void> applySound(SoundProfile profile) async {
    _sound = profile;
    final player = _player;
    try {
      if (player.volume != profile.volume) {
        await player.setVolume(profile.volume);
      }
      if (_canSkipSilence) {
        await player.setSkipSilenceEnabled(profile.skipSilence);
      }
    } on Object {
      // Máy không chịu thì thôi, nhạc vẫn phát như cũ.
    }
    await _effects?.apply(profile);
  }

  @override
  Future<void> setNext(Uri? source) async {
    if (!_isOpen) return;
    final id = _loadId;
    try {
      final count = _player.audioSources.length;
      if (count > _index + 1) {
        await _player.removeAudioSourceRange(_index + 1, count);
      }
      if (source != null && id == _loadId) {
        await _player.addAudioSource(audioSourceOf(source));
      }
    } on Object {
      // Không chuẩn bị được bài kế thì tới lúc hết bài sẽ mở như thường.
    }
  }

  void _onIndex(int? index) {
    if (index == null || _isLoading || index <= _index) return;
    _index = index;
    _advanced.add(null);
  }

  void _checkForSilentFailure() {
    if (_isOpen && _player.processingState == ProcessingState.idle) {
      _fail(_player.playbackEvent.errorCode);
    }
  }

  /// Một lỗi có thể đến qua nhiều đường; mỗi lần mở chỉ báo một lần.
  void _fail([int? code]) {
    if (_hasFailed || (!_isOpen && !_isLoading)) return;
    _hasFailed = true;
    _isOpen = false;
    _failures.add(failureOf(code));
  }

  @override
  Future<void> play() async {
    _shouldPlay = true;
    if (_isOpen) _startPlaying();
  }

  /// `play` của just_audio chỉ hoàn tất khi dừng phát, nên không chờ.
  void _startPlaying() => unawaited(_player.play().catchError((Object _) {}));

  @override
  Future<void> pause() {
    _shouldPlay = false;
    return _player.pause();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> stop() {
    _loadId++;
    _shouldPlay = false;
    _isOpen = false;
    _isLoading = false;
    return _player.stop();
  }

  void _emitStatus() {
    if (!_statuses.isClosed) _statuses.add(status);
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _statuses.close();
    await _advanced.close();
    await _failures.close();
  }
}
