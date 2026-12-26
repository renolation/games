import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../sound/data/channel_sound_format.dart';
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

/// Hai mã của bản just_audio riêng, xem `AudioPlayer.java`.
const _dsdUnsupportedCode = 20000001;
const _outputRefusedCode = 20000002;

EngineFailure failureOf(int? code) => switch (code) {
  _dsdUnsupportedCode => EngineFailure.unsupportedDsd,
  _ when _networkErrorCodes.contains(code) => EngineFailure.network,
  _ => EngineFailure.other,
};

class JustAudioEngine implements AudioEngine, SoundOutput {
  JustAudioEngine([this._capabilities = SoundCapabilities.none]) {
    _attach();
  }

  /// Tăng âm lượng và kiểu tiếng ra chỉ đặt được lúc tạo bộ phát.
  void _attach() {
    final effects = _effects = _isHighResolution || _areEffectsBroken
        ? null
        : JustAudioEffects.of(_capabilities);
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
        // Phiên âm thanh mới thì hiệu ứng được tạo lại với mức của máy.
        _player.androidAudioSessionIdStream.distinct().listen(
          (_) => unawaited(_effects?.reapply()),
        ),
      );
  }

  late AudioPlayer _player;

  /// Null khi máy không tăng âm lượng được, hoặc đang phát 24-bit.
  JustAudioEffects? _effects;
  final SoundCapabilities _capabilities;
  static const _format = ChannelSoundFormat();
  bool _areEffectsBroken = false;
  bool _isEqualizerSent = false;
  bool _isHighResolution = false;

  /// Đổi bộ phát xong thì mở lại những bài này ở đúng chỗ cũ.
  Uri? _current;
  Uri? _next;
  Duration _lastPosition = Duration.zero;
  bool _isReplacing = false;
  bool _mustReopen = false;
  final _refusals = StreamController<void>.broadcast();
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
  Stream<void> get highResolutionRefusals => _refusals.stream;

  @override
  bool get canPlayDsd => defaultTargetPlatform == TargetPlatform.android;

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
  }) {
    _next = null;
    return _load(source, position: position, play: play);
  }

  Future<void> _load(
    Uri source, {
    required Duration position,
    required bool play,
  }) async {
    final id = ++_loadId;
    _current = source;
    _lastPosition = position;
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
      // Lỗi không phải của bài hát: có thể máy không gắn được hiệu ứng. Nhạc
      // quan trọng hơn, nên bỏ hiệu ứng và mở lại.
      _areEffectsBroken = true;
      await _replacePlayer();
    } finally {
      if (id == _loadId) _isLoading = false;
    }
  }

  /// Tạo bộ phát mới theo cài đặt hiện tại rồi phát tiếp đúng chỗ đang nghe.
  Future<void> _replacePlayer() async {
    // Gạt công tắc nhanh thì lần trước chưa kịp mở lại bài, lần này phải mở.
    if (!_isReplacing) {
      _mustReopen = _isOpen || _isLoading;
      // Cuộc gọi làm bộ phát tự dừng mà không đi qua [pause].
      if (_isOpen && !_isLoading) {
        _shouldPlay = _player.playing;
        _lastPosition = status.position;
      }
    }
    _isReplacing = true;
    final (old, speed) = (_player, _player.speed);
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    // Bài đang mở dở ở bộ phát cũ không còn giá trị.
    final id = ++_loadId;
    _isLoading = false;
    _isOpen = false;
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    _attach();
    final player = _player;
    unawaited(old.dispose().catchError((Object _) {}));
    await player.setSpeed(_isHighResolution ? 1 : speed);
    await _applyToPlayer(_sound);
    if (!identical(player, _player)) return;
    // Số khác nghĩa là đã có lệnh mở bài mới hoặc lệnh dừng hẳn.
    if (_current case final source? when _mustReopen && id == _loadId) {
      await _load(source, position: _lastPosition, play: _shouldPlay);
      if (!identical(player, _player)) return;
      if (_next case final next? when _isOpen) await setNext(next);
    }
    if (!identical(player, _player)) return;
    _isReplacing = false;
    _emitStatus();
  }

  /// Máy không nhận tiếng 24-bit: về kiểu thường, nhạc phải phát tiếp. Bộ phát
  /// đã dừng, nên dùng chỗ nghe được lần cuối chứ không hỏi nó.
  Future<void> _leaveHighResolution() async {
    _isReplacing = true;
    _mustReopen = true;
    _isHighResolution = false;
    await _format.setHighResolution(enabled: false);
    await _replacePlayer();
    if (!_refusals.isClosed) _refusals.add(null);
  }

  @override
  Future<void> applySound(SoundProfile profile) async {
    final wanted = profile.highResolution;
    final before = _sound;
    _sound = profile;
    // Mỗi lần gửi là một lần chuyển dần sang bộ lọc mới, nên chỉ gửi khi đổi.
    // Lần đầu thì luôn gửi: phần Android có thể còn giữ mức của lần mở trước.
    if (!_isEqualizerSent ||
        !identical(before.filters, profile.filters) ||
        before.preampDb != profile.preampDb) {
      _isEqualizerSent = true;
      await _format.setEqualizer(profile.filters, preampDb: profile.preampDb);
    }
    if (wanted != _isHighResolution) {
      _isHighResolution = wanted;
      await _format.setHighResolution(enabled: wanted);
      // Người dùng gạt qua gạt lại nhanh: lần gạt cuối tự lo.
      if (_isHighResolution != wanted) return;
      return _replacePlayer();
    }
    await _applyToPlayer(profile);
  }

  Future<void> _applyToPlayer(SoundProfile profile) async {
    final player = _player;
    try {
      if (player.volume != profile.volume) {
        await player.setVolume(profile.volume);
      }
      if (_capabilities.canSkipSilence) {
        await player.setSkipSilenceEnabled(profile.skipSilence);
      }
    } on Object {
      // Máy không chịu thì thôi, nhạc vẫn phát như cũ.
    }
    await _effects?.boost(profile.boostDb);
  }

  @override
  Future<void> setNext(Uri? source) async {
    _next = source;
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
    _current = _next;
    _next = null;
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
    if (code == _outputRefusedCode && _isHighResolution) {
      unawaited(_leaveHighResolution());
      return;
    }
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
  Future<void> seek(Duration position) {
    _lastPosition = position;
    return _player.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> stop() {
    _loadId++;
    _shouldPlay = false;
    _isOpen = false;
    _isLoading = false;
    _current = null;
    _next = null;
    return _player.stop();
  }

  void _emitStatus() {
    if (_isReplacing || _statuses.isClosed) return;
    final status = this.status;
    if (status.phase == EnginePhase.ready) _lastPosition = status.position;
    _statuses.add(status);
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _statuses.close();
    await _advanced.close();
    await _failures.close();
    await _refusals.close();
  }
}
