/// Một file nhạc như hệ điều hành báo về. Trường nào máy không biết thì null.
class LocalSong {
  const LocalSong({
    required this.id,
    required this.title,
    required this.duration,
    this.artist,
    this.album,
    this.albumArtist,
    this.albumId,
    this.folder,
    this.path,
    this.discNo,
    this.trackNo,
    this.year,
    this.genre,
    this.suffix,
    this.sizeBytes,
    this.bitRate,
    this.sampleRate,
    this.bitDepth,
    this.addedAt,
    this.modifiedAt,
  });

  final String id;
  final String title;
  final Duration duration;
  final String? artist;
  final String? album;
  final String? albumArtist;
  final String? albumId;

  /// Tên thư mục chứa file.
  final String? folder;

  /// Xem `Track.path`.
  final String? path;
  final int? discNo;
  final int? trackNo;
  final int? year;
  final String? genre;
  final String? suffix;
  final int? sizeBytes;

  /// kbps.
  final int? bitRate;
  final int? sampleRate;
  final int? bitDepth;
  final DateTime? addedAt;
  final DateTime? modifiedAt;

  /// File không có ca sĩ và album: Android lấy tên thư mục làm tên album.
  bool get isUntagged => artist == null && (album == null || album == folder);
}
