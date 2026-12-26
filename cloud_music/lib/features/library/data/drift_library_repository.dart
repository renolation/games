import 'package:drift/drift.dart';

import '../../../core/covers/cover_ref.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/text_normalizer.dart';
import '../domain/entities/album.dart';
import '../domain/entities/artist.dart';
import '../domain/entities/media_key.dart';
import '../domain/entities/search_results.dart';
import '../domain/entities/track.dart';
import '../domain/repositories/library_repository.dart';
import 'track_mapper.dart';

class DriftLibraryRepository implements LibraryRepository, LibraryWriter {
  DriftLibraryRepository(this._db);

  static const _searchLimit = 50;

  /// SQLite giới hạn số tham số trong một câu lệnh.
  static const _keysPerQuery = 400;

  final AppDatabase _db;

  @override
  Stream<List<Album>> watchAlbums() => (_db.select(
    _db.albums,
  )..orderBy(_albumOrder)).map((r) => r.toAlbum()).watch();

  static final List<OrderingTerm Function($AlbumsTable)> _albumOrder = [
    (a) => OrderingTerm.asc(a.artistSort),
    (a) => OrderingTerm.asc(a.year, nulls: NullsOrder.last),
    (a) => OrderingTerm.asc(a.titleSort),
    (a) => OrderingTerm.asc(a.remoteId),
  ];

  @override
  Stream<List<Album>> watchRecentlyAdded({required int limit}) =>
      (_db.select(_db.albums)
            ..orderBy([_newestFirst, (a) => OrderingTerm.asc(a.titleSort)])
            ..limit(limit))
          .map((r) => r.toAlbum())
          .watch();

  static OrderingTerm _newestFirst($AlbumsTable a) =>
      OrderingTerm.desc(a.addedAt, nulls: NullsOrder.last);

  @override
  Stream<List<Album>> watchShelf({required int limit}) =>
      (_db.select(_db.albums)
            ..orderBy([
              (a) => OrderingTerm.desc(a.lastPlayedAt, nulls: NullsOrder.last),
              _newestFirst,
              (a) => OrderingTerm.asc(a.titleSort),
            ])
            ..limit(limit))
          .map((r) => r.toAlbum())
          .watch();

  @override
  Stream<List<Artist>> watchArtists() => _artists().watch();

  Selectable<Artist> _artists({
    String where = '1',
    List<String> args = const [],
  }) => _db
      .customSelect(
        'SELECT a.artist, a.artist_sort, a.account_id, a.cover_id, '
        'COUNT(*) AS albums, SUM(('
        'SELECT COUNT(*) FROM tracks t '
        'WHERE t.account_id = a.account_id AND t.album_id = a.remote_id'
        ')) AS songs, MAX(COALESCE(a.year, 0)) '
        'FROM albums a WHERE $where '
        'GROUP BY a.artist_sort ORDER BY a.artist_sort',
        variables: [for (final arg in args) Variable.withString(arg)],
        readsFrom: {_db.albums, _db.tracks},
      )
      .map(
        (row) => Artist(
          name: row.read('artist'),
          sortKey: row.read('artist_sort'),
          albumCount: row.read('albums'),
          songCount: row.read('songs'),
          cover: CoverRef.of(
            row.read('account_id'),
            row.readNullable('cover_id'),
          ),
        ),
      );

  @override
  Stream<List<Album>> watchArtistAlbums(String artistSortKey) =>
      (_db.select(_db.albums)
            ..where((a) => a.artistSort.equals(artistSortKey))
            ..orderBy(_albumOrder))
          .map((r) => r.toAlbum())
          .watch();

  @override
  Stream<List<Track>> watchSongs() =>
      (_db.select(_db.tracks)..orderBy([
            (t) => OrderingTerm.asc(t.titleSort),
            (t) => OrderingTerm.asc(t.remoteId),
          ]))
          .map((r) => r.toTrack())
          .watch();

  @override
  Stream<Album?> watchAlbum(MediaKey key) =>
      (_db.select(_db.albums)..where(
            (a) =>
                a.accountId.equals(key.accountId) & a.remoteId.equals(key.id),
          ))
          .map((r) => r.toAlbum())
          .watchSingleOrNull();

  @override
  Stream<List<Track>> watchAlbumTracks(MediaKey key) =>
      (_db.select(_db.tracks)
            ..where(
              (t) =>
                  t.accountId.equals(key.accountId) & t.albumId.equals(key.id),
            )
            ..orderBy(_trackOrder))
          .map((r) => r.toTrack())
          .watch();

  /// Thiếu số đĩa coi là đĩa 1, thiếu số bài thì xuống cuối đĩa.
  static final List<OrderingTerm Function($TracksTable)> _trackOrder = [
    (t) => OrderingTerm.asc(coalesce([t.discNo, const Constant(1)])),
    (t) => OrderingTerm.asc(t.trackNo, nulls: NullsOrder.last),
    (t) => OrderingTerm.asc(t.titleSort),
  ];

  @override
  Stream<Map<String, int>> watchSongCounts() {
    final count = countAll();
    return (_db.selectOnly(_db.tracks)
          ..addColumns([_db.tracks.accountId, count])
          ..groupBy([_db.tracks.accountId]))
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              row.read(_db.tracks.accountId)!: row.read(count)!,
          },
        );
  }

  @override
  Future<List<Track>> artistTracks(String artistSortKey) {
    final query =
        _db.select(_db.tracks).join([
            innerJoin(
              _db.albums,
              _db.albums.accountId.equalsExp(_db.tracks.accountId) &
                  _db.albums.remoteId.equalsExp(_db.tracks.albumId),
            ),
          ])
          ..where(_db.albums.artistSort.equals(artistSortKey))
          ..orderBy([
            for (final term in _albumOrder) term(_db.albums),
            for (final term in _trackOrder) term(_db.tracks),
          ]);
    return query.map((row) => row.readTable(_db.tracks).toTrack()).get();
  }

  @override
  Future<Artist?> artistOf(Track track) async {
    // Ca sĩ trong thư viện gom theo album artist. Bài trong album tuyển tập
    // thì ưu tiên ca sĩ của chính bài đó, không có mới lấy của album.
    final albumKey = track.albumKey;
    final album = albumKey == null ? null : await watchAlbum(albumKey).first;
    for (final name in {track.artist, ?album?.artist}) {
      if (name.isEmpty) continue;
      final found = await _artists(
        where: 'a.artist_sort = ?',
        args: [sortKeyOf(name)],
      ).getSingleOrNull();
      if (found != null) return found;
    }
    return null;
  }

  @override
  Future<List<Track>> similarTracks(Track track, {required int limit}) async {
    Future<List<Track>> pick(Expression<bool> Function($TracksTable t) where) =>
        (_db.select(_db.tracks)
              ..where(
                (t) =>
                    where(t) &
                    (t.accountId.equals(track.key.accountId) &
                            t.remoteId.equals(track.key.id))
                        .not(),
              )
              ..orderBy([(_) => OrderingTerm.random()])
              ..limit(limit))
            .map((r) => r.toTrack())
            .get();

    final genre = track.genre;
    final byArtist = track.artist.isEmpty
        ? const <Track>[]
        : await pick((t) => t.artist.equals(track.artist));
    final byGenre = genre == null || byArtist.length >= limit
        ? const <Track>[]
        : await pick(
            (t) =>
                t.genre.lower().equals(genre.toLowerCase()) &
                t.artist.equals(track.artist).not(),
          );
    return [...byArtist, ...byGenre].take(limit).toList();
  }

  @override
  Stream<bool> watchHasGain() => _db
      .customSelect(
        'SELECT EXISTS(SELECT 1 FROM tracks WHERE track_gain IS NOT NULL) AS e',
        readsFrom: {_db.tracks},
      )
      .map((row) => row.read<bool>('e'))
      .watchSingle();

  @override
  Future<List<Track>> tracksByKeys(List<MediaKey> keys) async {
    final idsByAccount = <String, Set<String>>{};
    for (final key in keys) {
      idsByAccount.putIfAbsent(key.accountId, () => {}).add(key.id);
    }
    final found = <MediaKey, Track>{};
    for (final MapEntry(key: accountId, value: ids) in idsByAccount.entries) {
      final all = ids.toList();
      for (var i = 0; i < all.length; i += _keysPerQuery) {
        final rows =
            await (_db.select(_db.tracks)..where(
                  (t) =>
                      t.accountId.equals(accountId) &
                      t.remoteId.isIn(all.skip(i).take(_keysPerQuery)),
                ))
                .get();
        for (final row in rows) {
          final track = row.toTrack();
          found[track.key] = track;
        }
      }
    }
    return [for (final key in keys) ?found[key]];
  }

  @override
  Future<SearchResults> search(String query) async {
    final words = normalizeForSearch(query)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const SearchResults();
    final patterns = [for (final word in words) '%${_escapeLike(word)}%'];

    Expression<bool> matches(TextColumn column) => Expression.and([
      for (final pattern in patterns)
        column.likeExp(
          Variable.withString(pattern),
          escape: const Constant(r'\'),
        ),
    ]);

    // Tên bắt đầu bằng từ khóa thì đứng trước.
    final prefix = '${_escapeLike(words.join(' '))}%';
    OrderingTerm prefixFirst(TextColumn column) => OrderingTerm.desc(
      column.likeExp(Variable.withString(prefix), escape: const Constant(r'\')),
    );

    final (albums, tracks, artists) = await (
      (_db.select(_db.albums)
            ..where((a) => matches(a.searchText))
            ..orderBy([
              (a) => prefixFirst(a.titleSort),
              (a) => OrderingTerm.asc(a.titleSort),
            ])
            ..limit(_searchLimit))
          .map((r) => r.toAlbum())
          .get(),
      (_db.select(_db.tracks)
            ..where((t) => matches(t.searchText))
            ..orderBy([
              (t) => prefixFirst(t.titleSort),
              (t) => OrderingTerm.asc(t.titleSort),
            ])
            ..limit(_searchLimit))
          .map((r) => r.toTrack())
          .get(),
      _artists(
        where: [for (final _ in patterns) r"a.artist_sort LIKE ? ESCAPE '\'"]
            .join(' AND '),
        args: patterns,
      ).get(),
    ).wait;
    return SearchResults(
      albums: albums,
      tracks: tracks,
      artists: artists.take(_searchLimit).toList(),
    );
  }

  static String _escapeLike(String text) =>
      text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

  @override
  Future<void> markAlbumPlayed(MediaKey key, DateTime at) =>
      (_db.update(_db.albums)..where(
            (a) =>
                a.accountId.equals(key.accountId) & a.remoteId.equals(key.id),
          ))
          .write(AlbumsCompanion(lastPlayedAt: Value(at)));

  @override
  Future<int> beginRun(String accountId) async {
    Future<int> latest(TableInfo<Table, Object?> table) async {
      final row = await _db
          .customSelect(
            'SELECT COALESCE(MAX(sync_run), 0) AS run '
            'FROM ${table.actualTableName} WHERE account_id = ?',
            variables: [Variable.withString(accountId)],
          )
          .getSingle();
      return row.read<int>('run');
    }

    final (albums, tracks) = await (
      latest(_db.albums),
      latest(_db.tracks),
    ).wait;
    return (albums > tracks ? albums : tracks) + 1;
  }

  @override
  Future<void> writePage(
    String accountId,
    int run, {
    required List<Album> albums,
    required List<Track> tracks,
  }) => _db.batch((batch) {
    for (final album in albums) {
      final row = AlbumsCompanion.insert(
        accountId: accountId,
        remoteId: album.key.id,
        title: album.title,
        titleSort: sortKeyOf(album.title),
        artist: album.artist,
        artistSort: sortKeyOf(album.artist),
        searchText: normalizeForSearch('${album.title} ${album.artist}'),
        year: Value(album.year),
        coverId: Value(album.coverId),
        addedAt: Value(album.addedAt),
        syncRun: run,
      );
      // Không đụng tới lastPlayedAt: server không biết trường này.
      batch.insert(_db.albums, row, onConflict: DoUpdate((_) => row));
    }
    for (final track in tracks) {
      final row = TracksCompanion.insert(
        accountId: accountId,
        remoteId: track.key.id,
        albumId: Value(track.albumId),
        title: track.title,
        titleSort: sortKeyOf(track.title),
        artist: track.artist,
        albumTitle: track.albumTitle,
        searchText: normalizeForSearch(
          '${track.title} ${track.artist} ${track.albumTitle}',
        ),
        discNo: Value(track.discNo),
        trackNo: Value(track.trackNo),
        durationMs: track.duration.inMilliseconds,
        suffix: Value(track.suffix),
        bitDepth: Value(track.bitDepth),
        sampleRate: Value(track.sampleRate),
        bitRate: Value(track.bitRate),
        sizeBytes: Value(track.sizeBytes),
        coverId: Value(track.coverId),
        genre: Value(track.genre),
        addedAt: Value(track.addedAt),
        trackGain: Value(track.gain),
        trackPeak: Value(track.peak),
        // Server không gửi số lượt nghe thì giữ số đang có.
        serverPlays: Value.absentIfNull(track.serverPlays),
        serverPlayedAt: Value.absentIfNull(track.serverPlayedAt),
        path: Value(track.path),
        syncRun: run,
      );
      batch.insert(_db.tracks, row, onConflict: DoUpdate((_) => row));
    }
  });

  @override
  Future<void> finishRun(
    String accountId,
    int run,
    DateTime at, {
    required bool prune,
  }) => _db.transaction(() async {
    if (prune) await _deleteUnseen(accountId, run);
    await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId)))
        .write(AccountsCompanion(lastSyncAt: Value(at)));
  });

  @override
  Future<void> clear(String accountId) => _db.transaction(() async {
    await (_db.delete(
      _db.tracks,
    )..where((t) => t.accountId.equals(accountId))).go();
    await (_db.delete(
      _db.albums,
    )..where((a) => a.accountId.equals(accountId))).go();
  });

  Future<void> _deleteUnseen(String accountId, int run) async {
    // Nhạc đã tải thì giữ lại, kể cả khi server không còn: đó là file của
    // người dùng, chỉ họ mới được xóa.
    await _db.customUpdate(
      'DELETE FROM tracks WHERE account_id = ?1 AND sync_run <> ?2 '
      'AND NOT EXISTS (SELECT 1 FROM downloads d '
      'WHERE d.account_id = tracks.account_id '
      'AND d.track_id = tracks.remote_id)',
      variables: [Variable.withString(accountId), Variable.withInt(run)],
      updates: {_db.tracks},
      updateKind: UpdateKind.delete,
    );
    await _db.customUpdate(
      'DELETE FROM albums WHERE account_id = ?1 AND sync_run <> ?2 '
      'AND NOT EXISTS (SELECT 1 FROM tracks t '
      'WHERE t.account_id = albums.account_id '
      'AND t.album_id = albums.remote_id)',
      variables: [Variable.withString(accountId), Variable.withInt(run)],
      updates: {_db.albums},
      updateKind: UpdateKind.delete,
    );
  }
}
