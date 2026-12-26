import 'dart:async';
import 'dart:math';

import '../../../core/network/network_monitor.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import 'audio_engine.dart';
import 'entities/play_queue.dart';
import 'entities/playback_state.dart';
import 'repositories/playback_repository.dart';
import 'track_resolver.dart';

/// Mọi luật phát nhạc: sang bài, chờ mạng, bài hỏng, hẹn giờ tắt. Không biết
/// gì về giao diện, thông báo hệ thống hay thư viện phát nhạc bên dưới.
class PlaybackController {
  PlaybackController({
    required this._engine,
    required this._resolver,
    required this._network,
    required this._repository,
    required this._random,
    required this._now,
    required this._shouldPrepareNext,
    this._onListened,
  }) {
    _subscriptions
      ..add(_engine.statuses.listen(_onStatus))
      ..add(_engine.advanced.listen((_) => _onAdvanced()))
      ..add(_engine.failures.listen((f) => unawaited(_onFailure(f))))
      ..add(_network.changes.listen(_onNetworkChanged));
  }

  /// Bài hỏng liên tiếp tới số này thì dừng, để không lướt hết cả danh sách.
  static const maxBrokenInARow = 3;

  /// Đang phát mà đứng chờ dữ liệu lâu hơn mức này thì kiểm tra lại mạng.
  static const stallTimeout = Duration(seconds: 12);
  static const _maxRetryDelay = Duration(seconds: 30);
  static const _restartThreshold = Duration(seconds: 3);
  static const _savePositionEvery = Duration(seconds: 5);

  /// Phát qua được đoạn này sau khi tua thì chỗ tua tới là ổn.
  static const _seekProvenAfter = Duration(seconds: 5);

  /// Tua tới gần cuối hơn mức này mà hết bài thì là hết thật.
  static const _minLeftAfterSeek = Duration(seconds: 30);

  final AudioEngine _engine;
  final TrackResolver _resolver;
  final NetworkMonitor _network;
  final PlaybackRepository _repository;
  final Random _random;
  final DateTime Function() _now;
  final bool Function() _shouldPrepareNext;

  /// Đã nghe quá nửa bài, hoặc quá 4 phút.
  final void Function(Track track, DateTime startedAt)? _onListened;

  final _subscriptions = <StreamSubscription<Object?>>[];
  final _states = StreamController<PlaybackState>.broadcast();
  final _positions = StreamController<PlaybackPosition>.broadcast();
  final _notices = StreamController<PlaybackNotice>.broadcast();

  PlaybackState _state = const PlaybackState();
  PlaybackPosition _position = const PlaybackPosition();

  /// Tăng mỗi khi mở bài mới; việc bất đồng bộ của lần trước thấy số khác thì
  /// tự bỏ.
  int _generation = 0;
  int _nextRequest = 0;
  bool _isLoaded = false;
  bool _isOpening = false;
  bool _isHandlingFailure = false;
  bool _isLocal = false;

  /// Như [_isLocal], cho bài kế đã chuẩn bị sẵn.
  bool _isNextLocal = false;
  bool _wasReady = false;
  int _retries = 0;
  int _brokenInARow = 0;
  Duration _failedAt = Duration.zero;

  /// Bài DSD trong máy đã thử mở mà bộ phát không đọc được.
  final _unsupported = <MediaKey>{};

  /// Đang lướt qua một đoạn bài DSD, đã báo rồi thì không báo nữa.
  bool _isSkippingDsd = false;

  /// Chỗ giữa bài vừa nhảy tới mà chưa phát qua được.
  Duration? _unprovenSeek;

  int _waitAttempts = 0;
  Timer? _waitTimer;
  Timer? _stallTimer;
  Timer? _sleepTimer;
  DateTime? _savedPositionAt;
  DateTime? _startedAt;
  bool _isListenReported = false;

  PlaybackState get state => _state;
  Stream<PlaybackState> get states => _states.stream;
  PlaybackPosition get position => _position;
  Stream<PlaybackPosition> get positions => _positions.stream;
  Stream<PlaybackNotice> get notices => _notices.stream;

  /// Khôi phục hàng đợi của lần mở app trước, ở trạng thái tạm dừng.
  Future<void> restore() async {
    final saved = await _repository.load();
    if (saved == null || saved.queue.isEmpty || !_state.queue.isEmpty) return;
    _emit(_state.copyWith(queue: saved.queue));
    _setPosition(saved.position);
  }

  Future<void> playTracks(
    List<Track> tracks, {
    String? label,
    int? startAt,
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    await _open(
      PlayQueue.of(
        tracks,
        label: label,
        startAt: startAt,
        shuffle: shuffle,
        repeat: _state.queue.repeat == QueueRepeat.one
            ? QueueRepeat.off
            : _state.queue.repeat,
        added: _state.queue.added,
        random: _random,
      ),
    );
  }

  Future<void> play() async {
    if (_state.queue.isEmpty) return;
    if (_state.phase == PlayPhase.waiting) return _retryWaiting();
    if (!_isLoaded) return _load(play: true, position: _position.position);
    _emit(_state.copyWith(phase: PlayPhase.playing));
    await _engine.play();
  }

  Future<void> pause() async {
    _stopWaiting();
    _stallTimer?.cancel();
    if (_isOpening) {
      // Bài đang mở dở sẽ mở xong ở trạng thái dừng.
      _generation++;
      _isOpening = false;
      _isLoaded = false;
    }
    _emit(_state.copyWith(phase: PlayPhase.paused));
    _repository.savePosition(_position.position);
    await _engine.pause();
  }

  Future<void> toggle() => _state.isActive ? pause() : play();

  Future<void> skipNext() async {
    final next = _state.queue.next();
    if (next != null) await _open(next, play: _state.isActive);
  }

  /// Đã nghe hơn vài giây thì về đầu bài, giống mọi app nghe nhạc khác.
  Future<void> skipPrevious() async {
    if (_position.position > _restartThreshold) return seek(Duration.zero);
    final queue = _state.queue;
    // Dừng ở bài DSD thì nó lại đẩy về bài đang nghe, không lùi qua được.
    final previous = await _nearestPlayable(queue, (q) => q.previous());
    if (!identical(queue, _state.queue)) return;
    if (previous == null) return seek(Duration.zero);
    await _open(previous, play: _state.isActive);
  }

  Future<void> seek(Duration target) async {
    final max = _position.duration;
    final clamped = target.isNegative
        ? Duration.zero
        : (max > Duration.zero && target > max ? max : target);
    _setPosition(clamped);
    _repository.savePosition(clamped);
    if (!_isLoaded || _isOpening) return;
    _unprovenSeek = clamped;
    await _engine.seek(clamped);
  }

  Future<void> jumpToAdded(int index) => _open(_state.queue.jumpToAdded(index));

  Future<void> jumpToUpcoming(int index) =>
      _open(_state.queue.jumpToUpcoming(index));

  Future<void> playNext(List<Track> tracks) =>
      _enqueue(tracks, _state.queue.playNext);

  Future<void> addLast(List<Track> tracks) =>
      _enqueue(tracks, _state.queue.addLast);

  Future<void> _enqueue(
    List<Track> tracks,
    PlayQueue Function(List<Track>) add,
  ) async {
    if (tracks.isEmpty) return;
    final wasEmpty = _state.queue.isEmpty;
    final queue = add(tracks);
    if (wasEmpty) return _open(queue);
    await editQueue((_) => queue);
  }

  /// Phát [track] rồi tới [others]. Bài đó đang phát sẵn thì chỉ thay phần phía
  /// sau, không phát lại từ đầu.
  Future<void> playWith(
    Track track,
    List<Track> others, {
    required String label,
  }) async {
    final tracks = [track, ...others];
    if (_state.track?.key != track.key) {
      return playTracks(tracks, label: label, startAt: 0);
    }
    await editQueue(
      (queue) => PlayQueue.of(
        tracks,
        label: label,
        startAt: 0,
        repeat: queue.repeat,
        added: queue.added,
        random: _random,
      ),
    );
  }

  /// Sửa phần phía sau của hàng đợi. Bài đang phát không được đổi.
  Future<void> editQueue(PlayQueue Function(PlayQueue queue) edit) async {
    if (_state.queue.isEmpty) return;
    _emit(_state.copyWith(queue: edit(_state.queue)));
    await _prepareNext();
  }

  Future<void> toggleShuffle() => editQueue(
    (queue) => queue.withShuffle(enabled: !queue.isShuffled, random: _random),
  );

  Future<void> cycleRepeat() => editQueue(
    (queue) => queue.withRepeat(
      QueueRepeat.values[(queue.repeat.index + 1) % QueueRepeat.values.length],
    ),
  );

  Future<void> setSpeed(double speed) async {
    _emit(_state.copyWith(speed: speed));
    await _engine.setSpeed(speed);
  }

  Future<void> setSleepTimer(SleepTimer? timer) async {
    _sleepTimer?.cancel();
    _emit(_state.copyWith(sleepTimer: () => timer));
    final endsAt = timer?.endsAt;
    if (endsAt != null) {
      _sleepTimer = Timer(endsAt.difference(_now()), () {
        _emit(_state.copyWith(sleepTimer: () => null));
        unawaited(pause());
      });
    }
    // Hẹn hết bài thì không được chuẩn bị bài kế, không thì nó tự phát tiếp.
    await _prepareNext();
  }

  /// Gọi khi cài đặt chuẩn bị bài kế đổi.
  Future<void> refreshNext() => _prepareNext();

  /// Bỏ mọi bài của một nguồn vừa bị gỡ. Đang phát bài của nguồn khác thì
  /// không được ngắt.
  Future<void> removeAccount(String accountId) async {
    final next = _state.queue.withoutAccount(accountId);
    if (identical(next, _state.queue)) return;
    if (_state.track?.key.accountId != accountId) {
      return editQueue((_) => next);
    }
    if (next.isEmpty) return clear();
    // Bài đang mở không còn nữa: dừng ở bài kế còn lại, không tự phát.
    _stopWaiting();
    _stallTimer?.cancel();
    _isOpening = false;
    _settle();
    await _open(next, play: false);
  }

  Future<void> clear() async {
    _generation++;
    _stopWaiting();
    _stallTimer?.cancel();
    _isLoaded = false;
    _isOpening = false;
    _emit(
      _state.copyWith(
        queue: const PlayQueue.empty(),
        phase: PlayPhase.paused,
        sleepTimer: () => null,
      ),
    );
    _sleepTimer?.cancel();
    _setPosition(Duration.zero);
    await _engine.stop();
  }

  Future<void> _open(PlayQueue queue, {bool play = true}) {
    _retries = 0;
    _emit(_state.copyWith(queue: queue));
    _startTrack();
    if (play) return _load(play: true, position: Duration.zero);
    // Đang dừng thì chỉ đổi bài, bấm phát mới tải.
    _generation++;
    _isLoaded = false;
    return _engine.stop();
  }

  void _startTrack() {
    _startedAt = _now();
    _isListenReported = false;
    _setPosition(Duration.zero);
    _repository.savePosition(Duration.zero);
  }

  Future<void> _load({
    required bool play,
    required Duration position,
    bool transcode = false,
  }) async {
    final track = _state.track;
    if (track == null) return;
    final generation = ++_generation;
    _stopWaiting(resetAttempts: false);
    _isOpening = true;
    _isLoaded = false;
    _isHandlingFailure = false;
    _wasReady = false;
    _unprovenSeek = position;
    _startedAt ??= _now();
    _emit(_state.copyWith(phase: play ? PlayPhase.loading : PlayPhase.paused));
    _setPosition(position);
    _watchForStall();

    final source = await _resolve(track, transcode: transcode);
    if (generation != _generation) return;
    if (source == null) {
      _isOpening = false;
      return _onBroken(track);
    }
    if (_isUnplayable(track, source)) {
      _isOpening = false;
      return _skipDsd();
    }
    _isLocal = source.isLocal;
    await _engine.load(source.uri, position: position, play: play);
    if (generation != _generation) return;
    _isOpening = false;
    // Có lỗi trong lúc mở thì _onFailure đang lo.
    if (_isHandlingFailure || _state.phase == PlayPhase.waiting) return;
    _isLoaded = true;
    _onStatus(_engine.status);
    await _prepareNext();
  }

  Future<void> _prepareNext() async {
    if (!_isLoaded) return;
    final request = ++_nextRequest;
    final generation = _generation;
    final isLastSong =
        _state.sleepTimer != null && _state.sleepTimer!.endsAt == null;
    final next = isLastSong || !_shouldPrepareNext()
        ? null
        : _state.queue.afterCurrent()?.current;
    var source = next == null ? null : await _resolve(next);
    if (next != null && _isUnplayable(next, source)) source = null;
    if (request != _nextRequest || generation != _generation) return;
    _isNextLocal = source?.isLocal ?? false;
    await _engine.setNext(source?.uri);
  }

  void _onStatus(EngineStatus status) {
    if (_state.queue.isEmpty) return;
    if (_state.phase == PlayPhase.waiting || _isHandlingFailure) return;
    // Đang mở bài mới thì bộ phát vẫn còn báo trạng thái của bài cũ.
    if (status.phase == EnginePhase.idle || !_isLoaded) return;

    _setPosition(
      status.position,
      buffered: status.buffered,
      duration: status.duration,
    );
    if (status.phase == EnginePhase.ready) {
      _wasReady = true;
      _isSkippingDsd = false;
    }

    if (status.phase == EnginePhase.completed) {
      unawaited(_onCompleted());
      return;
    }
    // Cuộc gọi đến hay rút tai nghe làm bộ phát tự dừng.
    final phase = !status.isPlaying
        ? PlayPhase.paused
        : status.phase == EnginePhase.ready
        ? PlayPhase.playing
        : PlayPhase.loading;
    if (phase != _state.phase) {
      _emit(_state.copyWith(phase: phase));
      if (phase == PlayPhase.paused) {
        _repository.savePosition(status.position);
      }
    }
    if (phase == PlayPhase.loading) {
      _watchForStall();
    } else {
      _stallTimer?.cancel();
      _stallTimer = null;
    }
    if (phase == PlayPhase.playing) _onProgress(status.position);
  }

  void _onProgress(Duration position) {
    final seek = _unprovenSeek;
    if (seek != null && position > seek + _seekProvenAfter) {
      _unprovenSeek = null;
    }
    // Chạy qua được chỗ lỗi cũ một đoạn thì coi như đã ổn.
    if (position > _failedAt + const Duration(seconds: 5)) {
      _retries = 0;
      _brokenInARow = 0;
      _waitAttempts = 0;
      _failedAt = Duration.zero;
    }
    final now = _now();
    final savedAt = _savedPositionAt;
    if (savedAt == null || now.difference(savedAt) >= _savePositionEvery) {
      _savedPositionAt = now;
      _repository.savePosition(position);
    }
    final track = _state.track;
    if (_isListenReported || track == null) return;
    final half = _position.duration ~/ 2;
    const fourMinutes = Duration(minutes: 4);
    final threshold = half < fourMinutes ? half : fourMinutes;
    if (threshold > Duration.zero && position >= threshold) {
      _isListenReported = true;
      _onListened?.call(track, _startedAt ?? now);
    }
  }

  /// iOS đoán chỗ tua trong file FLAC đang tải. Đoán trượt thì nó coi như bài
  /// đã hết, dù còn cả bài phía sau.
  bool _isCutShort() {
    final seek = _unprovenSeek;
    final track = _state.track;
    return seek != null &&
        seek > Duration.zero &&
        track != null &&
        track.duration - seek > _minLeftAfterSeek;
  }

  Future<void> _playFromStart() => _load(play: true, position: Duration.zero);

  void _onAdvanced() {
    if (!_isLoaded) return;
    if (_isCutShort()) return unawaited(_playFromStart());
    final next = _state.queue.afterCurrent();
    if (next == null) return;
    _retries = 0;
    _isLocal = _isNextLocal;
    _emit(_state.copyWith(queue: next));
    _startTrack();
    unawaited(_prepareNext());
  }

  Future<void> _onCompleted() async {
    if (_isCutShort()) return _playFromStart();
    _isLoaded = false;
    final timer = _state.sleepTimer;
    final next = _state.queue.afterCurrent();
    if (timer != null && timer.endsAt == null) {
      _emit(_state.copyWith(sleepTimer: () => null));
      if (next != null) return _open(next, play: false).then((_) => _settle());
      return _rewind();
    }
    if (next == null) return _rewind();
    await _open(next);
  }

  void _settle() => _emit(_state.copyWith(phase: PlayPhase.paused));

  /// Hết hàng đợi: dừng ở đầu bài cuối, bấm phát thì nghe lại.
  Future<void> _rewind() async {
    _generation++;
    _setPosition(Duration.zero);
    _repository.savePosition(Duration.zero);
    _settle();
    await _engine.stop();
  }

  Future<void> _onFailure(EngineFailure failure) async {
    final track = _state.track;
    if (_isHandlingFailure || track == null) return;
    if (!_isLoaded && !_isOpening) return;
    _isHandlingFailure = true;
    final generation = ++_generation;
    final wasReady = _wasReady;
    final position = _position.position;
    _isLoaded = false;
    _isOpening = false;
    _failedAt = position;
    _stallTimer?.cancel();
    if (failure == EngineFailure.unsupportedDsd) {
      final isHandled = await _onUnsupportedDsd(track, wasReady, position);
      if (isHandled || generation != _generation) return;
    }
    try {
      // Hệ điều hành báo mất mạng thì tin nó: lúc mạng chập chờn, ping của app
      // có thể vẫn qua, và hỏi ping sẽ đổ lỗi oan cho bài hát.
      final isServerGone =
          !_isLocal &&
          (failure == EngineFailure.network ||
              !await _resolver.isReachable(track.key.accountId));
      if (generation != _generation) return;
      if (isServerGone) {
        if (_state.isActive) return _wait();
        return;
      }
    } finally {
      // Người dùng đã mở bài khác thì cờ này thuộc về lần mở đó.
      if (generation == _generation) _isHandlingFailure = false;
    }
    if (_retries++ > 0) return _onBroken(track);
    // Mở không nổi ngay từ đầu thường là máy không giải mã được file gốc.
    // Đang nghe mà đứt thì chỉ cần mở lại đúng chỗ cũ.
    await _load(
      play: _state.isActive,
      position: position,
      transcode: !wasReady && !_isLocal,
    );
  }

  Future<void> _onBroken(Track track) async {
    _isLoaded = false;
    _brokenInARow++;
    final next = _state.queue.next();
    if (_brokenInARow >= maxBrokenInARow || next == null) {
      _notices.add(
        _brokenInARow >= maxBrokenInARow
            ? const PlaybackGaveUp()
            : TrackSkipped(track),
      );
      _brokenInARow = 0;
      return _rewind();
    }
    _notices.add(TrackSkipped(track));
    await _open(next, play: _state.isActive);
  }

  /// Bài DSD trên server thì nhờ server đổi sang dạng khác: file gốc quá nặng
  /// để phát qua mạng.
  Future<PlayableSource?> _resolve(
    Track track, {
    bool transcode = false,
  }) async {
    final source = await _resolver.resolve(track, transcode: transcode);
    if (transcode || !track.isDsd || source == null || source.isLocal) {
      return source;
    }
    return _resolver.resolve(track, transcode: true);
  }

  bool _isUnplayable(Track track, PlayableSource? source) =>
      track.isDsd &&
      (source?.isLocal ?? false) &&
      (!_engine.canPlayDsd || _unsupported.contains(track.key));

  /// Trả về false khi không tìm ra bài nào gây lỗi; khi đó coi là lỗi thường.
  Future<bool> _onUnsupportedDsd(
    Track track,
    bool wasReady,
    Duration position,
  ) async {
    // Bài đang nghe đã mở được, nên lỗi là của bài kế chuẩn bị sẵn.
    final culprit = wasReady ? _state.queue.afterCurrent()?.current : track;
    if (culprit == null || !culprit.isDsd || !_unsupported.add(culprit.key)) {
      return false;
    }
    _isHandlingFailure = false;
    if (wasReady) {
      await _load(play: _state.isActive, position: position);
    } else {
      await _skipDsd();
    }
    return true;
  }

  /// Đi từ [from] theo [step] tới bài phát được. Null khi không còn bài nào;
  /// số bước có hạn vì hàng đợi đang lặp thì không bao giờ hết.
  Future<PlayQueue?> _nearestPlayable(
    PlayQueue from,
    PlayQueue? Function(PlayQueue queue) step,
  ) async {
    var queue = step(from);
    var left = from.tracks.length + from.added.length;
    while (queue != null && left-- > 0) {
      final track = queue.current;
      if (track == null) return null;
      if (!track.isDsd) return queue;
      if (!_isUnplayable(track, await _resolver.resolve(track))) return queue;
      queue = step(queue);
    }
    return null;
  }

  /// Không tính vào [maxBrokenInARow]: file không hỏng, và một album DSD dài
  /// không được chặn những bài phía sau.
  Future<void> _skipDsd() async {
    if (!_isSkippingDsd) _notices.add(const DsdSkipped());
    _isSkippingDsd = true;
    final generation = _generation;
    final next = await _nearestPlayable(_state.queue, (q) => q.next());
    if (generation != _generation) return;
    if (next == null) {
      _isSkippingDsd = false;
      return _rewind();
    }
    await _open(next, play: _state.isActive);
  }

  void _watchForStall() {
    _stallTimer ??= Timer(stallTimeout, () async {
      _stallTimer = null;
      final track = _state.track;
      if (_state.phase != PlayPhase.loading || track == null || _isLocal) {
        return;
      }
      final generation = _generation;
      final isReachable = await _resolver.isReachable(track.key.accountId);
      if (generation != _generation || _state.phase != PlayPhase.loading) {
        return;
      }
      if (isReachable) return _watchForStall();
      _generation++;
      _isLoaded = false;
      _isOpening = false;
      _wait();
      await _engine.stop();
    });
  }

  void _wait() {
    _stallTimer?.cancel();
    _stallTimer = null;
    _emit(_state.copyWith(phase: PlayPhase.waiting));
    _repository.savePosition(_position.position);
    _scheduleRetry();
  }

  /// 2, 4, 8... giây, tối đa 30 giây.
  void _scheduleRetry() {
    _waitTimer?.cancel();
    final seconds = min(_maxRetryDelay.inSeconds, 2 << min(_waitAttempts++, 4));
    _waitTimer = Timer(
      Duration(seconds: seconds),
      () => unawaited(_retryWaiting()),
    );
  }

  Future<void> _retryWaiting() async {
    final track = _state.track;
    if (_state.phase != PlayPhase.waiting || track == null) return;
    _waitTimer?.cancel();
    final generation = _generation;
    final source = await _resolver.resolve(track);
    final isPlayable =
        source != null &&
        (source.isLocal || await _resolver.isReachable(track.key.accountId));
    if (generation != _generation || _state.phase != PlayPhase.waiting) return;
    if (!isPlayable) return _scheduleRetry();
    _retries = 0;
    await _load(play: true, position: _position.position);
  }

  void _stopWaiting({bool resetAttempts = true}) {
    _waitTimer?.cancel();
    _waitTimer = null;
    if (resetAttempts) _waitAttempts = 0;
  }

  void _onNetworkChanged(NetworkKind kind) {
    if (kind == NetworkKind.none) return;
    _waitAttempts = 0;
    unawaited(_retryWaiting());
  }

  void _setPosition(
    Duration position, {
    Duration? buffered,
    Duration? duration,
  }) {
    final known = _state.track?.duration ?? Duration.zero;
    final next = PlaybackPosition(
      position: position,
      buffered: buffered ?? position,
      duration: duration ?? known,
    );
    if (next == _position) return;
    _position = next;
    if (!_positions.isClosed) _positions.add(next);
  }

  void _emit(PlaybackState next) {
    final isQueueChanged = !identical(next.queue, _state.queue);
    _state = next;
    if (_states.isClosed) return;
    if (isQueueChanged) _repository.saveQueue(next.queue);
    _states.add(next);
  }

  Future<void> dispose() async {
    _generation++;
    _waitTimer?.cancel();
    _stallTimer?.cancel();
    _sleepTimer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _states.close();
    await _positions.close();
    await _notices.close();
  }
}
