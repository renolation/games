import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text()();
  TextColumn get userName => text()();
  TextColumn get product => text()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AlbumRow')
@TableIndex(name: 'albums_sort', columns: {#artistSort, #year, #titleSort})
class Albums extends Table {
  TextColumn get accountId => text()();
  TextColumn get remoteId => text()();
  TextColumn get title => text()();
  TextColumn get titleSort => text()();
  TextColumn get artist => text()();
  TextColumn get artistSort => text()();
  TextColumn get searchText => text()();
  IntColumn get year => integer().nullable()();
  TextColumn get coverId => text().nullable()();
  DateTimeColumn get addedAt => dateTime().nullable()();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();

  /// Lần đồng bộ cuối cùng còn thấy bản ghi này trên server.
  IntColumn get syncRun => integer()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, remoteId};
}

@DataClassName('TrackRow')
@TableIndex(name: 'tracks_album', columns: {#accountId, #albumId})
@TableIndex(name: 'tracks_title', columns: {#titleSort})
class Tracks extends Table {
  TextColumn get accountId => text()();
  TextColumn get remoteId => text()();
  TextColumn get albumId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get titleSort => text()();
  TextColumn get artist => text()();
  TextColumn get albumTitle => text()();
  TextColumn get searchText => text()();
  IntColumn get discNo => integer().nullable()();
  IntColumn get trackNo => integer().nullable()();
  IntColumn get durationMs => integer()();
  TextColumn get suffix => text().nullable()();
  IntColumn get bitDepth => integer().nullable()();
  IntColumn get sampleRate => integer().nullable()();
  IntColumn get bitRate => integer().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  TextColumn get coverId => text().nullable()();
  TextColumn get genre => text().nullable()();
  DateTimeColumn get addedAt => dateTime().nullable()();

  /// ReplayGain của riêng bài, tính bằng dB. Chỉ có khi server gửi về.
  RealColumn get trackGain => real().nullable()();
  RealColumn get trackPeak => real().nullable()();

  /// Số lượt nghe server đang giữ cho tài khoản này.
  IntColumn get serverPlays => integer().nullable()();
  DateTimeColumn get serverPlayedAt => dateTime().nullable()();

  /// Xem `Track.path`.
  TextColumn get path => text().nullable()();
  IntColumn get syncRun => integer()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, remoteId};
}

/// Bài yêu thích. Bài của server là bản sao những bài đã gắn sao trên server;
/// bài trong máy chỉ có ở đây.
@DataClassName('FavouriteRow')
class Favourites extends Table {
  TextColumn get accountId => text()();
  TextColumn get trackId => text()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, trackId};
}

/// Lượt nghe đếm trên máy này mà server chưa biết. Lượt đã gửi lên server thì
/// nằm ở `tracks.serverPlays`, nên cộng hai số không bị đếm hai lần.
@DataClassName('PlayStatRow')
class PlayStats extends Table {
  TextColumn get accountId => text()();
  TextColumn get trackId => text()();
  IntColumn get plays => integer()();
  DateTimeColumn get lastPlayedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, trackId};
}

@DataClassName('PlaylistRow')
class Playlists extends Table {
  TextColumn get accountId => text()();
  TextColumn get remoteId => text()();
  TextColumn get name => text()();
  BoolColumn get readOnly => boolean()();
  IntColumn get songCount => integer()();
  IntColumn get durationMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, remoteId};
}

class PlaylistTracks extends Table {
  TextColumn get accountId => text()();
  TextColumn get playlistId => text()();

  /// Vị trí trên server, đếm từ 0. Lệnh xóa bài cần đúng số này.
  IntColumn get position => integer()();
  TextColumn get trackId => text()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, playlistId, position};
}

@DataClassName('DownloadRow')
class Downloads extends Table {
  TextColumn get accountId => text()();
  TextColumn get trackId => text()();
  TextColumn get status => text()();

  /// Tên file, không phải đường dẫn đầy đủ: iOS đổi thư mục app sau khi cập nhật.
  TextColumn get fileName => text().nullable()();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, trackId};
}

@DataClassName('LyricsRow')
class TrackLyrics extends Table {
  TextColumn get accountId => text()();
  TextColumn get trackId => text()();

  /// Null nghĩa là server đã trả lời rằng bài này không có lời.
  TextColumn get content => text().nullable()();
  DateTimeColumn get checkedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, trackId};
}

@DataClassName('PlaybackRow')
class PlaybackStates extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  TextColumn get queueJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Accounts,
    Albums,
    Tracks,
    Playlists,
    PlaylistTracks,
    Downloads,
    TrackLyrics,
    PlaybackStates,
    Favourites,
    PlayStats,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'library'));

  @override
  int get schemaVersion => 4;

  /// Người dùng đã có thư viện và bài tải: chỉ thêm, không dựng lại.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, _) async {
      if (from < 2) await migrator.createTable(trackLyrics);
      if (from < 3) {
        await migrator.createTable(favourites);
        await migrator.createTable(playStats);
        for (final column in [
          tracks.genre,
          tracks.addedAt,
          tracks.trackGain,
          tracks.trackPeak,
          tracks.serverPlays,
          tracks.serverPlayedAt,
        ]) {
          await migrator.addColumn(tracks, column);
        }
      }
      if (from < 4) await migrator.addColumn(tracks, tracks.path);
    },
  );
}
