import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../../core/covers/cover_ref.dart';
import '../../../core/covers/cover_repository.dart';
import '../../../core/constants/app_strings.dart';
import '../../favourites/domain/favourite_repository.dart';
import '../../favourites/domain/toggle_favourite.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../domain/entities/playback_state.dart' as app;
import '../domain/playback_controller.dart';

/// Cầu nối giữa [PlaybackController] và màn hình khóa, thông báo, tai nghe.
class SystemMediaHandler extends BaseAudioHandler {
  /// Dừng lâu hơn mức này thì gỡ thông báo và cho hệ điều hành đóng app.
  static const _idleTimeout = Duration(minutes: 30);

  static const _favouriteAction = 'favourite';
  static const _shuffleAction = 'shuffle';

  PlaybackController? _controller;
  FavouriteRepository? _favourites;
  Set<MediaKey> _favouriteKeys = const {};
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
    CoverRepository covers,
    FavouriteRepository favourites, {
    required Future<Uri?> Function() defaultArt,
  }) {
    _controller = controller;
    _covers = covers;
    _favourites = favourites;
    _defaultArt = defaultArt;
    controller.states.listen(_onState);
    controller.positions.listen(_onPosition);
    favourites.watchKeys().listen((keys) {
      final key = controller.state.track?.key;
      final isChanged = keys.contains(key) != _favouriteKeys.contains(key);
      _favouriteKeys = keys;
      if (isChanged) _broadcast(controller.state);
    });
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
    final isFavourite = _favouriteKeys.contains(state.track?.key);
    final isShuffled = state.queue.isShuffled;
    playbackState.add(
      PlaybackState(
        // Từ Android 13 hệ thống tự xếp chỗ: ba nút chính trước, tim và trộn
        // sau.
        controls: [
          MediaControl.custom(
            androidIcon: isFavourite
                ? 'drawable/ic_favourite_on'
                : 'drawable/ic_favourite',
            label: isFavourite
                ? AppStrings.removeFavourite
                : AppStrings.addFavourite,
            name: _favouriteAction,
          ),
          MediaControl.skipToPrevious,
          state.isActive ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.custom(
            androidIcon: isShuffled
                ? 'drawable/ic_shuffle_on'
                : 'drawable/ic_shuffle',
            label: AppStrings.shuffle,
            name: _shuffleAction,
          ),
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [1, 2, 3],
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
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    final track = _controller?.state.track;
    if (track == null) return;
    switch (name) {
      case _favouriteAction:
        await toggleFavourite(_favourites!, track.key);
      case _shuffleAction:
        await _controller!.toggleShuffle();
    }
  }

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
