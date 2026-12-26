import '../../library/domain/entities/media_key.dart';

/// Những gì widget ngoài màn hình chính cần để vẽ.
class HomeWidgetState {
  const HomeWidgetState({this.song, this.albums = const []});

  /// Null khi hàng đợi trống.
  final HomeWidgetSong? song;

  /// Album nghe gần nhất, nhiều nhất [maxAlbums].
  final List<HomeWidgetAlbum> albums;

  static const maxAlbums = 4;
}

class HomeWidgetSong {
  const HomeWidgetSong({
    required this.title,
    required this.artist,
    required this.isPlaying,
    required this.isFavourite,
    required this.isShuffled,
    required this.progress,
    this.artPath,
  });

  final String title;
  final String artist;
  final bool isPlaying;
  final bool isFavourite;
  final bool isShuffled;

  /// Phần nghìn của bài.
  final int progress;
  final String? artPath;
}

class HomeWidgetAlbum {
  const HomeWidgetAlbum({required this.key, required this.title, this.artPath});

  final MediaKey key;
  final String title;
  final String? artPath;
}

/// Nút người dùng bấm trên widget.
sealed class HomeWidgetPress {
  const HomeWidgetPress();
}

enum HomeWidgetButton { favourite, previous, toggle, next, shuffle }

class ButtonPress extends HomeWidgetPress {
  const ButtonPress(this.button);

  final HomeWidgetButton button;
}

class AlbumPress extends HomeWidgetPress {
  const AlbumPress(this.album);

  final MediaKey album;
}

/// Phần nghìn đã phát.
int progressOf(Duration position, Duration duration) =>
    duration <= Duration.zero
    ? 0
    : (position.inMilliseconds * 1000 ~/ duration.inMilliseconds).clamp(
        0,
        1000,
      );

abstract interface class HomeWidget {
  Future<void> show(HomeWidgetState state);

  /// Gọi thường xuyên được: chỉ sửa thanh tiến trình.
  Future<void> showProgress(int progress);

  /// Bắt đầu nhận nút bấm. Nút bấm trước lúc này, khi app còn đang mở, được
  /// gửi ngay sau đó.
  Future<void> listen(Future<void> Function(HomeWidgetPress press) onPress);
}
