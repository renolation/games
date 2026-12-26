import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../../core/covers/cover_ref.dart';
import '../../../core/covers/cover_repository.dart';
import '../../library/domain/entities/track.dart';
import '../domain/entities/playback_state.dart' as app;
import '../domain/playback_controller.dart';

/// Cầu nối giữa [PlaybackController] và màn hình khóa, thông báo, tai nghe.
class SystemMediaHandler extends BaseAudioHandler {
  /// Dừng lâu hơn mức này thì gỡ thông báo và cho hệ điều hành đóng app.
  static const _idleTimeout = Duration(minutes: 30);

  PlaybackController? _controller;
  CoverRepository? _covers;
  Future<Uri?> Function()? _defaultArt;
  Track? _shown;
  Timer? _idleTimer;

  static Future<SystemMediaHandler> open() => AudioService.init(
    builder: SystemMediaHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'playback',
      androidNotificationChannelName: 'Playback',
      androidNotificationIcon: 'drawable/ic_notification',
      // Từ Android 12, app ở nền không được mở lại foreground service. Giữ nó
      // khi tạm dừng để nhạc phát lại được sau cuộc gọi.
      androidStopForegroundOnPause: false,
    ),
  );

  /// [defaultArt] là ảnh cho bài không có bìa.
  void attach(
    PlaybackController controller,
    CoverRepository covers, {
    required Future<Uri?> Function() defaultArt,
  }) {
    _controller = controller;
    _covers = covers;
    _defaultArt = defaultArt;
    controller.states.listen(_onState);
    controller.positions.listen(_onPosition);
    _onState(controller.state);
  }

  void _onState(app.PlaybackState state) {
    final track = state.track;
    if (track?.key != _shown?.key) {
      _shown = track;
      if (track == null) {
        mediaItem.add(null);
      } else {
        mediaItem.add(_item(track));
        unawaited(_addArtwork(track));
      }
    }
    _idleTimer?.cancel();
    if (track != null && !state.isActive) {
      _idleTimer = Timer(_idleTimeout, () => unawaited(super.stop()));
    }
    _broadcast(state);
  }

  /// Hệ thống tự tính vị trí theo thời gian; chỉ báo lại khi lệch, ví dụ vì
  /// tua hoặc đứng chờ mạng.
  void _onPosition(app.PlaybackPosition position) {
    final expected = playbackState.value.position;
    if ((position.position - expected).abs() > const Duration(seconds: 1)) {
      _broadcast(_controller!.state);
    }
  }

  void _broadcast(app.PlaybackState state) {
    final controller = _controller!;
    final isEmpty = state.track == null;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          state.isActive ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: isEmpty
            ? AudioProcessingState.idle
            : switch (state.phase) {
                app.PlayPhase.loading ||
                app.PlayPhase.waiting => AudioProcessingState.buffering,
                _ => AudioProcessingState.ready,
              },
        // Chờ mạng vẫn tính là đang phát, để hệ điều hành không đóng app
        // trước khi có mạng lại.
        playing: state.isActive,
        updatePosition: controller.position.position,
        bufferedPosition: controller.position.buffered,
        speed: state.speed,
      ),
    );
  }

  MediaItem _item(Track track, {Uri? art}) => MediaItem(
    id: '${track.key}',
    title: track.title,
    artist: track.artist,
    album: track.albumTitle,
    duration: track.duration,
    artUri: art,
  );

  Future<void> _addArtwork(Track track) async {
    final cover = track.cover;
    final file = cover == null
        ? null
        : await _covers?.file(cover, CoverSize.full);
    final art = file?.uri ?? await _defaultArt?.call();
    if (art == null || _shown?.key != track.key) return;
    mediaItem.add(_item(track, art: art));
  }

  @override
  Future<void> play() async => _controller?.play();
  @override
  Future<void> pause() async => _controller?.pause();
  @override
  Future<void> skipToNext() async => _controller?.skipNext();
  @override
  Future<void> skipToPrevious() async => _controller?.skipPrevious();
  @override
  Future<void> seek(Duration position) async => _controller?.seek(position);

  @override
  Future<void> stop() async {
    await _controller?.pause();
    await super.stop();
  }

  /// Vuốt app khỏi danh sách: đang phát thì phát tiếp, đang dừng thì thoát hẳn.
  @override
  Future<void> onTaskRemoved() async {
    if (!(_controller?.state.isActive ?? false)) await stop();
  }
}
