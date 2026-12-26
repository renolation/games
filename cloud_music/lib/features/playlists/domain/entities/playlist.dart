import '../../../../core/covers/cover_ref.dart';
import '../../../library/domain/entities/media_key.dart';
import '../../../library/domain/entities/track.dart';

class Playlist {
  const Playlist({
    required this.key,
    required this.name,
    required this.readOnly,
    required this.songCount,
    required this.duration,
    this.covers = const [],
  });

  final MediaKey key;
  final String name;
  final bool readOnly;
  final int songCount;
  final Duration duration;

  /// Tối đa bốn ảnh bìa khác nhau, để ghép thành ảnh của playlist.
  final List<CoverRef> covers;
}

class PlaylistEntry {
  const PlaylistEntry({required this.position, required this.track});

  /// Vị trí trên server. Có thể nhảy số khi một bài chưa có trong thư viện.
  final int position;
  final Track track;
}
