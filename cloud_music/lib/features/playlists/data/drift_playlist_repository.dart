import 'package:drift/drift.dart';

import '../../../core/covers/cover_ref.dart';
import '../../../core/database/app_database.dart';
import '../../library/data/track_mapper.dart';
import '../../library/domain/entities/media_key.dart';
import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import '../domain/entities/playlist.dart';
import '../domain/entities/remote_playlist.dart';
import '../domain/repositories/playlist_repository.dart';
import 'local_playlist_store.dart';

class DriftPlaylistRepository implements PlaylistRepository {
  DriftPlaylistRepository({required this._db, required this._sourceOf})
    : _local = LocalPlaylistStore(_db);

  final AppDatabase _db;
  final LocalPlaylistStore _local;
  final ServerSource? Function(String accountId) _sourceOf;

  @override
  Stream<List<Playlist>> watchAll() => _query('').watch();

  @override
  Stream<Playlist?> watch(MediaKey key) => _query(
    'WHERE p.account_id = ? AND p.remote_id = ?',
    [key.accountId, key.id],
  ).watchSingleOrNull();

  Selectable<Playlist> _query(String where, [List<String> args = const []]) =>
      _db
          .customSelect(
            // Bốn ảnh bìa đầu tiên không trùng, theo thứ tự trong playlist.
            'SELECT p.*, (SELECT GROUP_CONCAT(c.cover_id, CHAR(31)) FROM ('
            'SELECT t.cover_id FROM playlist_tracks e '
            'JOIN tracks t ON t.account_id = e.account_id '
            'AND t.remote_id = e.track_id '
            'WHERE e.account_id = p.account_id AND e.playlist_id = p.remote_id '
            'AND t.cover_id IS NOT NULL '
            'GROUP BY COALESCE(t.album_id, t.cover_id) '
            'ORDER BY MIN(e.position) LIMIT 4) c) AS covers '
            'FROM playlists p $where ORDER BY p.name COLLATE NOCASE',
            variables: [for (final arg in args) Variable.withString(arg)],
            readsFrom: {_db.playlists, _db.playlistTracks, _db.tracks},
          )
          .map((row) {
            final accountId = row.read<String>('account_id');
            return Playlist(
              key: MediaKey(accountId, row.read('remote_id')),
              name: row.read('name'),
              readOnly: row.read('read_only'),
              songCount: row.read('song_count'),
              duration: Duration(milliseconds: row.read('duration_ms')),
              covers: [
                for (final id
                    in row.readNullable<String>('covers')?.split('\x1F') ??
                        const <String>[])
                  CoverRef(accountId, id),
              ],
            );
          });

  @override
  Stream<List<PlaylistEntry>> watchEntries(MediaKey key) {
    final entries = _db.playlistTracks;
    final query =
        _db.select(entries).join([
            innerJoin(
              _db.tracks,
              _db.tracks.accountId.equalsExp(entries.accountId) &
                  _db.tracks.remoteId.equalsExp(entries.trackId),
            ),
          ])
          ..where(
            entries.accountId.equals(key.accountId) &
                entries.playlistId.equals(key.id),
          )
          ..orderBy([OrderingTerm.asc(entries.position)]);
    return query
        .map(
          (row) => PlaylistEntry(
            position: row.readTable(entries).position,
            track: row.readTable(_db.tracks).toTrack(),
          ),
        )
        .watch();
  }

  @override
  Future<void> syncAccount(String accountId) async {
    if (accountId == MediaKey.localAccountId) return _local.recountAll();
    final source = _source(accountId);
    final remote = <RemotePlaylist>[];
    for (final summary in await source.fetchPlaylists()) {
      try {
        remote.add(await source.fetchPlaylist(summary.id));
      } on SourceException catch (error) {
        // Bị xóa ở máy khác ngay lúc này.
        if (error.kind != SourceErrorKind.notFound) rethrow;
      }
    }
    await _db.transaction(() async {
      await (_db.delete(
        _db.playlists,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.playlistTracks,
      )..where((t) => t.accountId.equals(accountId))).go();
      for (final playlist in remote) {
        await _write(accountId, playlist);
      }
    });
  }

  @override
  Future<void> refresh(MediaKey key) async {
    if (key.isLocal) return _local.recount(key.id);
    final playlist = await _source(key.accountId).fetchPlaylist(key.id);
    await _db.transaction(() => _write(key.accountId, playlist));
  }

  Future<void> _write(String accountId, RemotePlaylist playlist) async {
    await _db
        .into(_db.playlists)
        .insertOnConflictUpdate(
          PlaylistsCompanion.insert(
            accountId: accountId,
            remoteId: playlist.id,
            name: playlist.name,
            readOnly: playlist.readOnly,
            songCount: playlist.songCount,
            durationMs: playlist.duration.inMilliseconds,
          ),
        );
    await (_db.delete(_db.playlistTracks)..where(
          (t) =>
              t.accountId.equals(accountId) & t.playlistId.equals(playlist.id),
        ))
        .go();
    await _db.batch(
      (batch) => batch.insertAll(_db.playlistTracks, [
        for (final (index, trackId) in playlist.trackIds.indexed)
          PlaylistTracksCompanion.insert(
            accountId: accountId,
            playlistId: playlist.id,
            position: index,
            trackId: trackId,
          ),
      ]),
    );
  }

  @override
  Future<MediaKey> create(
    String accountId,
    String name, {
    List<MediaKey> tracks = const [],
  }) async {
    if (accountId == MediaKey.localAccountId) {
      return MediaKey(
        accountId,
        await _local.create(name, _idsOn(accountId, tracks)),
      );
    }
    final id = await _source(accountId)
        .createPlaylist(name, _idsOn(accountId, tracks));
    final key = MediaKey(accountId, id);
    await refresh(key);
    return key;
  }

  @override
  Future<void> addTracks(MediaKey key, List<MediaKey> tracks) async {
    if (key.isLocal) {
      return _local.add(key.id, _idsOn(key.accountId, tracks));
    }
    await _source(key.accountId)
        .addToPlaylist(key.id, _idsOn(key.accountId, tracks));
    await refresh(key);
  }

  @override
  Future<void> removeEntry(MediaKey key, PlaylistEntry entry) async {
    if (key.isLocal) return _local.removeAt(key.id, entry.position);
    final source = _source(key.accountId);
    // Playlist có thể đã đổi ở máy khác, khi đó vị trí cũ trỏ sang bài khác.
    final current = await source.fetchPlaylist(key.id);
    final ids = current.trackIds;
    final isUnchanged =
        entry.position < ids.length &&
        ids[entry.position] == entry.track.key.id;
    if (isUnchanged) await source.removeFromPlaylist(key.id, entry.position);
    await refresh(key);
    if (!isUnchanged) throw const SourceException(SourceErrorKind.notFound);
  }

  @override
  Future<void> rename(MediaKey key, String name) async {
    if (key.isLocal) return _local.rename(key.id, name);
    await _source(key.accountId).renamePlaylist(key.id, name);
    await refresh(key);
  }

  @override
  Future<void> delete(MediaKey key) async {
    if (!key.isLocal) await _source(key.accountId).deletePlaylist(key.id);
    await _db.transaction(() async {
      await (_db.delete(_db.playlists)..where(
            (t) =>
                t.accountId.equals(key.accountId) & t.remoteId.equals(key.id),
          ))
          .go();
      await (_db.delete(_db.playlistTracks)..where(
            (t) =>
                t.accountId.equals(key.accountId) & t.playlistId.equals(key.id),
          ))
          .go();
    });
  }

  ServerSource _source(String accountId) =>
      _sourceOf(accountId) ??
      (throw const SourceException(SourceErrorKind.unreachable));

  static List<String> _idsOn(String accountId, List<MediaKey> keys) => [
    for (final key in keys)
      if (key.accountId == accountId) key.id,
  ];
}
