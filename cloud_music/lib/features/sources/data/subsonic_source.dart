import 'dart:math';

import '../../library/domain/entities/album.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../../lyrics/domain/entities/lyrics.dart';
import '../../playlists/domain/entities/remote_playlist.dart';
import '../domain/entities/server_info.dart';
import '../domain/entities/source_exception.dart';
import '../domain/music_source.dart';
import 'subsonic_client.dart';

class SubsonicSource implements ServerSource {
  SubsonicSource({required this.accountId, required this._client});

  static const pageSize = 500;

  /// Đủ ngắn để URL không vượt giới hạn thường gặp 8 KB của proxy.
  static const idsPerRequest = 100;
  static const _parallelAlbums = 4;

  @override
  final String accountId;

  @override
  bool get canBeEmpty => false;
  final SubsonicClient _client;

  @override
  Uri streamUri(
    String trackId, {
    bool transcode = false,
  }) => _client.uri('stream', {
    'id': trackId,
    if (transcode) ...{'format': 'mp3', 'maxBitRate': 320} else 'format': 'raw',
  });

  @override
  Uri coverUri(String coverId, {required int size}) =>
      _client.uri('getCoverArt', {'id': coverId, 'size': size});

  @override
  Future<ServerInfo> ping() async {
    final response = await _client.call(
      'ping',
      const {},
      const Duration(seconds: 8),
    );
    return ServerInfo(
      product: _string(response['type']) ?? 'subsonic',
      userName: _client.userName,
    );
  }

  @override
  Stream<LibraryPage> fetchLibrary() async* {
    // OpenSubsonic: từ khóa rỗng trả về mọi thứ. Server cũ trả về rỗng hoặc
    // báo lỗi, khi đó đi vòng qua danh sách album.
    var albumOffset = 0;
    var songOffset = 0;
    while (true) {
      final LibraryPage page;
      try {
        page = await _searchAll(albumOffset, songOffset);
      } on SourceException catch (error) {
        final isRejected =
            songOffset == 0 &&
            (error.kind == SourceErrorKind.server ||
                error.kind == SourceErrorKind.notFound);
        if (!isRejected) rethrow;
        break;
      }
      if (page.tracks.isEmpty && songOffset == 0) break;
      // Chỉ dừng ở trang rỗng: có server trả ít hơn số đã xin.
      if (page.tracks.isEmpty && page.albums.isEmpty) return;
      yield page;
      albumOffset += page.albums.length;
      songOffset += page.tracks.length;
    }
    yield* _fetchByAlbum();
  }

  Future<LibraryPage> _searchAll(int albumOffset, int songOffset) async {
    final response = await _client.call('search3', {
      'query': '',
      'artistCount': 0,
      'albumCount': pageSize,
      'albumOffset': albumOffset,
      'songCount': pageSize,
      'songOffset': songOffset,
    });
    final result = _map(response['searchResult3']);
    return LibraryPage(
      albums: _list(result['album']).map(_album).nonNulls.toList(),
      tracks: _list(result['song']).map(_track).nonNulls.toList(),
    );
  }

  Stream<LibraryPage> _fetchByAlbum() async* {
    for (var offset = 0; ; offset += pageSize) {
      final response = await _client.call('getAlbumList2', {
        'type': 'alphabeticalByName',
        'size': pageSize,
        'offset': offset,
      });
      final ids = [
        for (final album in _list(_map(response['albumList2'])['album']))
          ?_string(album['id']),
      ];
      for (var i = 0; i < ids.length; i += _parallelAlbums) {
        final albums = await Future.wait([
          for (final id in ids.skip(i).take(_parallelAlbums))
            _client.call('getAlbum', {'id': id}),
        ]);
        final json = [for (final album in albums) _map(album['album'])];
        yield LibraryPage(
          albums: json.map(_album).nonNulls.toList(),
          tracks: [
            for (final album in json)
              ..._list(album['song']).map(_track).nonNulls,
          ],
        );
      }
      if (ids.length < pageSize) return;
    }
  }

  @override
  Future<List<RemotePlaylist>> fetchPlaylists() async {
    final response = await _client.call('getPlaylists');
    return [
      for (final json in _list(_map(response['playlists'])['playlist']))
        ?_playlist(json),
    ];
  }

  @override
  Future<RemotePlaylist> fetchPlaylist(String id) async {
    final response = await _client.call('getPlaylist', {'id': id});
    return _playlist(_map(response['playlist'])) ??
        (throw const SourceException(SourceErrorKind.notFound));
  }

  @override
  Future<String> createPlaylist(String name, List<String> trackIds) async {
    final response = await _client.call('createPlaylist', {
      'name': name,
      'songId': trackIds.take(idsPerRequest),
    });
    // Subsonic trước 1.14 không trả về playlist vừa tạo.
    final id =
        _string(_map(response['playlist'])['id']) ??
        (await fetchPlaylists()).where((p) => p.name == name).lastOrNull?.id ??
        (throw const SourceException(SourceErrorKind.server));
    await addToPlaylist(id, trackIds.skip(idsPerRequest).toList());
    return id;
  }

  @override
  Future<void> addToPlaylist(String id, List<String> trackIds) async {
    for (var i = 0; i < trackIds.length; i += idsPerRequest) {
      await _client.call('updatePlaylist', {
        'playlistId': id,
        'songIdToAdd': trackIds.skip(i).take(idsPerRequest),
      });
    }
  }

  @override
  Future<void> removeFromPlaylist(String id, int index) => _client.call(
    'updatePlaylist',
    {'playlistId': id, 'songIndexToRemove': index},
  );

  @override
  Future<void> renamePlaylist(String id, String name) =>
      _client.call('updatePlaylist', {'playlistId': id, 'name': name});

  @override
  Future<void> deletePlaylist(String id) =>
      _client.call('deletePlaylist', {'id': id});

  @override
  Future<Lyrics?> fetchLyrics(Track track) async {
    try {
      final response = await _client.call('getLyricsBySongId', {
        'id': track.key.id,
      });
      final entries = _list(_map(response['lyricsList'])['structuredLyrics']);
      return Lyrics.pick(entries.map(_structuredLyrics));
    } on SourceException catch (error) {
      // Server cũ không có lệnh này, và mỗi server báo một kiểu: mã 70, mã 0,
      // hoặc trang 404 không phải JSON.
      final isUnsupported = switch (error.kind) {
        SourceErrorKind.notFound ||
        SourceErrorKind.server ||
        SourceErrorKind.unsupportedVersion ||
        SourceErrorKind.notSubsonic => true,
        _ => false,
      };
      if (!isUnsupported) rethrow;
    }
    return _plainLyrics(track);
  }

  Future<Lyrics?> _plainLyrics(Track track) async {
    try {
      final response = await _client.call('getLyrics', {
        'artist': track.artist,
        'title': track.title,
      });
      final text = _string(_map(response['lyrics'])['value']);
      if (text == null) return null;
      return Lyrics.pick([Lyrics.plain(text.trim().split(RegExp(r'\r?\n')))]);
    } on SourceException catch (error) {
      if (error.kind == SourceErrorKind.notFound) return null;
      rethrow;
    }
  }

  Lyrics _structuredLyrics(Json json) {
    final lines = _list(json['line']).toList();
    String textOf(Json line) => _string(line['value'])?.trim() ?? '';
    // Thiếu giờ ở một dòng thì không chạy theo nhạc được nữa.
    if (json['synced'] != true || lines.any((l) => l['start'] is! num)) {
      return Lyrics.plain(lines.map(textOf));
    }
    // OpenSubsonic: offset dương nghĩa là lời hiện sớm hơn.
    final offset = switch (json['offset']) {
      final num value => value.toInt(),
      _ => 0,
    };
    return Lyrics.synced([
      for (final line in lines)
        LyricLine(
          textOf(line),
          start: Duration(
            milliseconds: max(0, (line['start']! as num).toInt() - offset),
          ),
        ),
    ]);
  }

  @override
  Future<void> reportPlayed(String trackId, DateTime at) => _client.call(
    'scrobble',
    {'id': trackId, 'time': at.millisecondsSinceEpoch, 'submission': true},
  );

  @override
  Future<Map<String, DateTime?>> fetchFavourites() async {
    final response = await _client.call('getStarred2');
    return {
      for (final song in _list(_map(response['starred2'])['song']))
        ?_string(song['id']): _time(song['starred']),
    };
  }

  @override
  Future<void> setFavourite(String trackId, {required bool isFavourite}) =>
      _client.call(isFavourite ? 'star' : 'unstar', {'id': trackId});

  Album? _album(Json json) {
    final id = _string(json['id']);
    if (id == null) return null;
    return Album(
      key: MediaKey(accountId, id),
      title: _string(json['name']) ?? _string(json['title']) ?? '',
      artist: _string(json['displayArtist']) ?? _string(json['artist']) ?? '',
      year: _positive(json['year']),
      coverId: _string(json['coverArt']),
      addedAt: _time(json['created']),
    );
  }

  Track? _track(Json json) {
    final id = _string(json['id']);
    if (id == null || json['isDir'] == true || json['isVideo'] == true) {
      return null;
    }
    final gain = _map(json['replayGain']);
    return Track(
      key: MediaKey(accountId, id),
      title: _string(json['title']) ?? '',
      artist: _string(json['displayArtist']) ?? _string(json['artist']) ?? '',
      albumTitle: _string(json['album']) ?? '',
      albumId: _string(json['albumId']),
      duration: Duration(seconds: _positive(json['duration']) ?? 0),
      discNo: _positive(json['discNumber']),
      trackNo: _positive(json['track']),
      suffix: _string(json['suffix']),
      bitDepth: _positive(json['bitDepth']),
      sampleRate: _positive(json['samplingRate']),
      bitRate: _positive(json['bitRate']),
      sizeBytes: _positive(json['size']),
      coverId: _string(json['coverArt']),
      genre: _string(json['genre']),
      addedAt: _time(json['created']),
      gain: _number(gain['trackGain']),
      peak: _number(gain['trackPeak']),
      serverPlays: _positive(json['playCount']),
      serverPlayedAt: _time(json['played']),
    );
  }

  RemotePlaylist? _playlist(Json json) {
    final id = _string(json['id']);
    if (id == null) return null;
    final owner = _string(json['owner']);
    final user = _client.userName;
    return RemotePlaylist(
      id: id,
      name: _string(json['name']) ?? '',
      // Người khác chia sẻ cho mình thì chỉ nghe được. Admin sửa được, nhưng
      // Subsonic không cho biết ai là admin.
      readOnly:
          json['readonly'] == true ||
          (owner != null &&
              user != null &&
              owner.toLowerCase() != user.toLowerCase()),
      songCount: _positive(json['songCount']) ?? 0,
      duration: Duration(seconds: _positive(json['duration']) ?? 0),
      trackIds: [
        for (final entry in _list(json['entry'])) ?_string(entry['id']),
      ],
    );
  }

  static Json _map(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  /// Server cũ đổi từ XML nên danh sách một phần tử có thể là một object.
  static Iterable<Json> _list(Object? value) => switch (value) {
    final List<Object?> items => items.whereType<Json>(),
    final Json item => [item],
    _ => const [],
  };

  /// Server cũ có thể trả id dạng số.
  static String? _string(Object? value) => switch (value) {
    final String text when text.isNotEmpty => text,
    final num number => '$number',
    _ => null,
  };

  static DateTime? _time(Object? value) =>
      DateTime.tryParse(_string(value) ?? '');

  static double? _number(Object? value) => switch (value) {
    final num number when number.isFinite => number.toDouble(),
    _ => null,
  };

  static int? _positive(Object? value) => switch (value) {
    final num number when number > 0 => number.toInt(),
    _ => null,
  };
}
