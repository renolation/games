import '../../../lyrics/domain/entities/lyrics.dart';

/// Thông tin ghi trong chính file nhạc. Không có thì null.
class SongTags {
  const SongTags({
    this.title,
    this.artist,
    this.album,
    this.albumArtist,
    this.trackNo,
    this.discNo,
    this.year,
    this.genre,
    this.lyrics = const [],
  });

  final String? title;
  final String? artist;
  final String? album;
  final String? albumArtist;
  final int? trackNo;
  final int? discNo;
  final int? year;
  final String? genre;

  /// Một file có thể có vài bản lời. Chọn bằng `Lyrics.pick`.
  final List<Lyrics> lyrics;
}
