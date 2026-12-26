import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/covers/cover_ref.dart';
import '../favourites/domain/toggle_favourite.dart';
import '../favourites/favourites_di.dart';
import '../library/library_di.dart';
import '../playback/playback_di.dart';
import 'data/channel_home_widget.dart';
import 'domain/home_widget.dart';

final homeWidgetProvider = Provider<HomeWidget>(
  (ref) => const ChannelHomeWidget(),
);

/// Thanh tiến trình chỉ nhích chừng này một lần: mỗi lần vẽ lại đều đánh thức
/// màn hình chính.
const _progressStep = Duration(seconds: 10);

/// Giữ widget đúng với bài đang phát. `bootstrap` theo dõi suốt đời app.
final homeWidgetSyncProvider = Provider<void>((ref) {
  final track = ref.watch(currentTrackProvider);
  final isPlaying = ref.watch(playbackProvider.select((s) => s.isActive));
  final isShuffled = ref.watch(
    playbackProvider.select((s) => s.queue.isShuffled),
  );
  final isFavourite =
      track != null && ref.watch(isFavouriteProvider(track.key));
  final albums = (ref.watch(shelfProvider).value ?? const []).take(
    HomeWidgetState.maxAlbums,
  );
  final covers = ref.watch(coverRepositoryProvider);
  final widget = ref.watch(homeWidgetProvider);

  var isCurrent = true;
  ref.onDispose(() => isCurrent = false);
  int progress() => track == null
      ? 0
      : progressOf(ref.read(playbackPositionProvider).position, track.duration);

  unawaited(() async {
    Future<String?> pathOf(CoverRef? cover, CoverSize size) async =>
        cover == null ? null : (await covers.file(cover, size))?.path;
    final art = await pathOf(track?.cover, CoverSize.full);
    final shown = [
      for (final album in albums)
        HomeWidgetAlbum(
          key: album.key,
          title: album.title,
          artPath: await pathOf(album.cover, CoverSize.thumb),
        ),
    ];
    // Trong lúc chờ ảnh, bài có thể đã đổi.
    if (!isCurrent) return;
    await widget.show(
      HomeWidgetState(
        song: track == null
            ? null
            : HomeWidgetSong(
                title: track.title,
                artist: track.artist,
                artPath: art,
                isPlaying: isPlaying,
                isFavourite: isFavourite,
                isShuffled: isShuffled,
                progress: progress(),
              ),
        albums: shown,
      ),
    );
  }());

  var last = ref.read(playbackPositionProvider).position;
  ref.listen(playbackPositionProvider.select((p) => p.position), (_, now) {
    if ((now - last).abs() < _progressStep) return;
    last = now;
    unawaited(widget.showProgress(progress()));
  });
});

/// Làm việc của nút trên widget.
final homeWidgetPressProvider =
    Provider<Future<void> Function(HomeWidgetPress)>(
      (ref) => (press) async {
        final player = ref.read(playbackControllerProvider);
        switch (press) {
          case ButtonPress(:final button):
            switch (button) {
              case HomeWidgetButton.favourite:
                final key = player.state.track?.key;
                if (key != null) {
                  await toggleFavourite(
                    ref.read(favouriteRepositoryProvider),
                    key,
                  );
                }
              case HomeWidgetButton.previous:
                await player.skipPrevious();
              case HomeWidgetButton.toggle:
                await player.toggle();
              case HomeWidgetButton.next:
                await player.skipNext();
              case HomeWidgetButton.shuffle:
                await player.toggleShuffle();
            }
          case AlbumPress(:final album):
            final library = ref.read(libraryRepositoryProvider);
            final tracks = await library.watchAlbumTracks(album).first;
            final title = (await library.watchAlbum(album).first)?.title;
            await player.playTracks(tracks, label: title);
        }
      },
    );
