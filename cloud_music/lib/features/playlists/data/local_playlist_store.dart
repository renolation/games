import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../library/domain/entities/media_key.dart';

/// Playlist của nhạc trong máy, lưu ngay trong cơ sở dữ liệu.
///
/// Bài không còn trong thư viện (file bị xóa, tháo thẻ nhớ, tắt công tắc) vẫn
/// giữ chỗ trong playlist và hiện lại khi file trở lại. Vì vậy vị trí có thể
/// nhảy số, và số bài chỉ đếm những bài đang có.
class LocalPlaylistStore {
  LocalPlaylistStore(this._db);

  static const _account = MediaKey.localAccountId;

  final AppDatabase _db;

  Future<String> create(String name, List<String> trackIds) =>
      _db.transaction(() async {
        final ids = await _query.map((row) => row.remoteId).get();
        final numbers = ids.map(int.tryParse).nonNulls;
        final id = '${numbers.fold(0, (a, b) => a > b ? a : b) + 1}';
        await _db
            .into(_db.playlists)
            .insert(
              PlaylistsCompanion.insert(
                accountId: _account,
                remoteId: id,
                name: name,
                readOnly: false,
                songCount: 0,
                durationMs: 0,
              ),
            );
        await add(id, trackIds);
        return id;
      });

  Future<void> add(String id, List<String> trackIds) =>
      _db.transaction(() async {
        final entries = _db.playlistTracks;
        final last = entries.position.max();
        final row =
            await (_db.selectOnly(entries)
                  ..addColumns([last])
                  ..where(_entriesOf(entries, id)))
                .getSingle();
        final from = (row.read(last) ?? -1) + 1;
        await _db.batch(
          (batch) => batch.insertAll(entries, [
            for (final (index, trackId) in trackIds.indexed)
              PlaylistTracksCompanion.insert(
                accountId: _account,
                playlistId: id,
                position: from + index,
                trackId: trackId,
              ),
          ]),
        );
        await recount(id);
      });

  Future<void> removeAt(String id, int position) => _db.transaction(() async {
    await (_db.delete(
      _db.playlistTracks,
    )..where((t) => _entriesOf(t, id) & t.position.equals(position))).go();
    await recount(id);
  });

  Future<void> rename(String id, String name) =>
      (_db.update(
            _db.playlists,
          )..where((p) => p.accountId.equals(_account) & p.remoteId.equals(id)))
          .write(PlaylistsCompanion(name: Value(name)));

  /// Gọi sau mỗi lần quét.
  Future<void> recountAll() async {
    for (final row in await _query.get()) {
      await recount(row.remoteId);
    }
  }

  Future<void> recount(String id) => _db.customUpdate(
    'UPDATE playlists SET (song_count, duration_ms) = ('
    'SELECT COUNT(*), COALESCE(SUM(t.duration_ms), 0) '
    'FROM playlist_tracks e JOIN tracks t '
    'ON t.account_id = e.account_id AND t.remote_id = e.track_id '
    'WHERE e.account_id = ?1 AND e.playlist_id = ?2) '
    'WHERE account_id = ?1 AND remote_id = ?2',
    variables: [Variable.withString(_account), Variable.withString(id)],
    updates: {_db.playlists},
    updateKind: UpdateKind.update,
  );

  SimpleSelectStatement<$PlaylistsTable, PlaylistRow> get _query =>
      _db.select(_db.playlists)..where((p) => p.accountId.equals(_account));

  static Expression<bool> _entriesOf($PlaylistTracksTable t, String id) =>
      t.accountId.equals(_account) & t.playlistId.equals(id);
}
