import '../../library/domain/entities/album.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../../sources/domain/music_source.dart';
import 'local_music_device.dart';
import 'local_song.dart';

/// Nhạc có sẵn trong máy, đọc như một nguồn bình thường.
class LocalSource implements MusicSource {
  const LocalSource(this._device);

  static const pageSize = 500;

  /// Ngắn hơn thì thường là tiếng báo hoặc ghi âm.
  static const minDuration = Duration(seconds: 30);

  static const variousArtists = 'Various Artists';

  final LocalMusicDevice _device;

  @override
  String get accountId => MediaKey.localAccountId;

  @override
  bool get canBeEmpty => true;

  @override
  Uri streamUri(String trackId, {bool transcode = false}) =>
      _device.uriOf(trackId);

  @override
  Stream<LibraryPage> fetchLibrary() async* {
    final albums = <String, _AlbumDraft>{};
    String? after;
    while (true) {
      final songs = await _device.songs(
        after: after,
        limit: pageSize,
        minDuration: minDuration,
      );
      if (songs.isEmpty) return;
      after = songs.last.id;
      final touched = <String>{};
      final tracks = <Track>[];
      for (final song in songs) {
        final albumId = song.albumId;
        _AlbumDraft? draft;
        if (albumId != null) {
          draft = (albums[albumId] ??= _AlbumDraft(song))..add(song);
          touched.add(albumId);
        }
        tracks.add(_track(song, draft));
      }
      // Album có thể nằm trên nhiều trang: ghi lại với những gì biết tới giờ.
      yield LibraryPage(
        albums: [for (final id in touched) albums[id]!.build(id)],
        tracks: tracks,
      );
    }
  }

  static Track _track(LocalSong song, _AlbumDraft? album) => Track(
    key: MediaKey(MediaKey.localAccountId, song.id),
    title: song.title,
    artist: song.artist ?? '',
    albumTitle: song.album ?? '',
    albumId: song.albumId,
    discNo: song.discNo,
    trackNo: song.trackNo,
    duration: song.duration,
    suffix: song.suffix,
    bitDepth: song.bitDepth,
    sampleRate: song.sampleRate,
    bitRate: song.bitRate,
    sizeBytes: song.sizeBytes,
    genre: song.genre,
    addedAt: song.addedAt,
    // Một ảnh cho cả album. File không có tag bị Android gom theo thư mục, các
    // bài không liên quan gì nhau nên mỗi bài một ảnh.
    coverId: album == null || _isUntagged(song) ? coverIdOf(song) : album.cover,
  );

  static bool _isUntagged(LocalSong song) =>
      song.artist == null && song.album == song.folder;

  /// Có giờ sửa file, để đổi ảnh bìa thì ảnh cũ trong cache tự hết hiệu lực.
  static String coverIdOf(LocalSong song) =>
      '${song.modifiedAt?.millisecondsSinceEpoch ?? 0}:${song.id}';

  static String songIdOfCover(String coverId) =>
      coverId.substring(coverId.indexOf(':') + 1);
}

class _AlbumDraft {
  _AlbumDraft(LocalSong first)
    : title = first.album ?? '',
      cover = LocalSource.coverIdOf(first);

  final String title;
  final String cover;
  final _artists = <String>{};
  String? _albumArtist;
  int? _year;
  DateTime? _addedAt;

  void add(LocalSong song) {
    _albumArtist ??= song.albumArtist;
    _year ??= song.year;
    _artists.add(song.artist ?? '');
    final added = song.addedAt;
    if (added != null && (_addedAt == null || added.isAfter(_addedAt!))) {
      _addedAt = added;
    }
  }

  Album build(String id) => Album(
    key: MediaKey(MediaKey.localAccountId, id),
    title: title,
    artist:
        _albumArtist ??
        (_artists.length == 1 ? _artists.single : LocalSource.variousArtists),
    year: _year,
    coverId: cover,
    addedAt: _addedAt,
  );
}
