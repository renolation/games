import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../library/data/track_mapper.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../domain/entities/auto_playlist.dart';
import '../domain/repositories/auto_playlist_repository.dart';

class DriftAutoPlaylistRepository implements AutoPlaylistRepository {
  DriftAutoPlaylistRepository(this._db);

  final AppDatabase _db;

  static const _plays = '(COALESCE(t.server_plays, 0) + COALESCE(s.plays, 0))';

  /// 0 nghĩa là chưa nghe lần nào.
  static const _lastPlayed =
      'MAX(COALESCE(t.server_played_at, 0), COALESCE(s.last_played_at, 0))';

  /// Bài cũ chưa đồng bộ lại thì chưa có ngày thêm riêng: lấy của album.
  static const _added = 'COALESCE(t.added_at, a.added_at)';

  static const _from =
      'FROM tracks t '
      'LEFT JOIN play_stats s '
      'ON s.account_id = t.account_id AND s.track_id = t.remote_id '
      'LEFT JOIN albums a '
      'ON a.account_id = t.account_id AND a.remote_id = t.album_id ';

  @override
  Stream<List<Track>> watch(AutoPlaylist list, {required DateTime now}) {
    final (query, args) = switch (list) {
      AutoPlaylist.favourites => (
        'JOIN favourites f '
            'ON f.account_id = t.account_id AND f.track_id = t.remote_id '
            // Nhạc trong máy đứng trước, rồi từng server; mới thích ở trên.
            "ORDER BY t.account_id <> '${MediaKey.localAccountId}', "
            't.account_id, f.added_at DESC, t.title_sort',
        const <Variable<Object>>[],
      ),
      AutoPlaylist.recentlyAdded => (
        'WHERE $_added >= ? '
            'ORDER BY $_added DESC, t.album_title, t.disc_no, t.track_no '
            'LIMIT ${AutoPlaylist.longListLimit}',
        [_daysBefore(now, AutoPlaylist.recentDays)],
      ),
      AutoPlaylist.mostPlayed => (
        'WHERE $_plays > 0 ORDER BY $_plays DESC, $_lastPlayed DESC '
            'LIMIT ${AutoPlaylist.mostPlayedLimit}',
        const <Variable<Object>>[],
      ),
      // Bài chưa nghe lần nào chỉ tính khi đã có trong thư viện đủ lâu.
      AutoPlaylist.notPlayedLately => (
        'WHERE $_lastPlayed < ?1 AND ($_lastPlayed > 0 OR $_added < ?1) '
            'ORDER BY $_lastPlayed = 0, $_lastPlayed, $_added, t.title_sort '
            'LIMIT ${AutoPlaylist.longListLimit}',
        [_daysBefore(now, AutoPlaylist.quietDays)],
      ),
    };
    return _db
        .customSelect(
          'SELECT t.* $_from$query',
          variables: args,
          readsFrom: {
            _db.tracks,
            _db.playStats,
            _db.albums,
            if (list == AutoPlaylist.favourites) _db.favourites,
          },
        )
        .asyncMap((row) => _db.tracks.mapFromRow(row))
        .watch()
        .map((rows) => [for (final row in rows) row.toTrack()]);
  }

  static Variable<Object> _daysBefore(DateTime now, int days) =>
      Variable.withDateTime(now.subtract(Duration(days: days)));

  @override
  Stream<int> watchFavouriteCount() => _db
      .customSelect(
        // Bài không còn trong thư viện vẫn giữ tim, nhưng không đếm.
        'SELECT COUNT(*) AS n FROM favourites f JOIN tracks t '
        'ON t.account_id = f.account_id AND t.remote_id = f.track_id',
        readsFrom: {_db.favourites, _db.tracks},
      )
      .map((row) => row.read<int>('n'))
      .watchSingle();

  @override
  Future<void> recordPlay(
    MediaKey key,
    DateTime at, {
    required bool isOnServer,
  }) {
    final args = [
      Variable.withString(key.accountId),
      Variable.withString(key.id),
      Variable.withDateTime(at),
    ];
    // Server vừa tự cộng một lượt; cộng theo để không phải chờ đồng bộ.
    return isOnServer
        ? _db.customUpdate(
            'UPDATE tracks SET server_plays = COALESCE(server_plays, 0) + 1, '
            'server_played_at = ?3 WHERE account_id = ?1 AND remote_id = ?2',
            variables: args,
            updates: {_db.tracks},
            updateKind: UpdateKind.update,
          )
        : _db.customInsert(
            'INSERT INTO play_stats '
            '(account_id, track_id, plays, last_played_at) '
            'VALUES (?1, ?2, 1, ?3) '
            'ON CONFLICT (account_id, track_id) '
            'DO UPDATE SET plays = plays + 1, last_played_at = ?3',
            variables: args,
            updates: {_db.playStats},
          );
  }

  @override
  Future<PlaySummary> playsOf(MediaKey key) async {
    final row = await _db
        .customSelect(
          'SELECT $_plays AS plays, $_lastPlayed AS last $_from'
          'WHERE t.account_id = ? AND t.remote_id = ?',
          variables: [
            Variable.withString(key.accountId),
            Variable.withString(key.id),
          ],
        )
        .getSingleOrNull();
    if (row == null) return const PlaySummary(plays: 0);
    return PlaySummary(
      plays: row.read('plays'),
      lastPlayedAt: row.read<int>('last') == 0
          ? null
          : row.read<DateTime>('last'),
    );
  }
}
