import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/library/domain/library_sync.dart';
import 'package:cloud_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:cloud_music/features/sources/domain/music_source.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late AppDatabase db;
  late DriftLibraryRepository library;
  late DriftPlaylistRepository playlists;
  late FakeServer server;
  late LibrarySync sync;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    library = DriftLibraryRepository(db);
    server = FakeServer();
    playlists = DriftPlaylistRepository(db: db, sourceOf: (_) => server);
    sync = LibrarySync(
      sourceOf: (id) => id == 'a' ? server : null,
      writer: library,
      syncFavourites: (_) async {},
      syncPlaylists: playlists.syncAccount,
      now: () => DateTime(2026),
    );
  });
  tearDown(() => db.close());

  Future<List<String>> songIds() async =>
      [for (final t in await library.watchSongs().first) t.key.id]..sort();

  test('album nhiều đĩa đúng thứ tự, thiếu số đĩa coi là đĩa 1', () async {
    server.pages = [
      LibraryPage(
        albums: [album('al1')],
        tracks: [
          track('d', disc: 2, no: 1),
          track('b', no: 2),
          track('e', disc: 2, no: 10),
          track('a', disc: 1, no: 1),
          track('c', title: 'Không số'),
        ],
      ),
    ];
    await sync.sync('a');
    final tracks = await library
        .watchAlbumTracks(const MediaKey('a', 'al1'))
        .first;
    expect([for (final t in tracks) t.key.id], ['a', 'b', 'c', 'd', 'e']);
  });

  test('album theo ca sĩ, năm, tên; bỏ mạo từ', () async {
    server.pages = [
      LibraryPage(
        albums: [
          album('1', artist: 'Zed', title: 'A'),
          album('2', artist: 'The Alpha', title: 'B', year: 2020),
          album('3', artist: 'The Alpha', title: 'C', year: 2010),
          album('4', artist: 'Beta', title: 'D'),
        ],
        tracks: [track('x', albumId: '2')],
      ),
    ];
    await sync.sync('a');
    final albums = await library.watchAlbums().first;
    expect([for (final a in albums) a.key.id], ['3', '2', '4', '1']);
    final artists = await library.watchArtists().first;
    expect(artists.first.name, 'The Alpha');
    expect((artists.first.albumCount, artists.first.songCount), (2, 1));
  });

  test('đồng bộ xong thì bỏ bài không còn trên server', () async {
    server.pages = [
      LibraryPage(albums: [album('al1')], tracks: [track('1'), track('2')]),
    ];
    await sync.sync('a');
    server.pages = [
      LibraryPage(albums: [album('al1')], tracks: [track('2'), track('3')]),
    ];
    await sync.sync('a');
    expect(await songIds(), ['2', '3']);
  });

  test('bị ngắt giữa chừng thì không mất gì', () async {
    server.pages = [
      LibraryPage(albums: [album('al1')], tracks: [track('1'), track('2')]),
    ];
    await sync.sync('a');
    server
      ..pages = [
        LibraryPage(tracks: [track('3')]),
      ]
      ..failure = SourceErrorKind.unreachable;
    await sync.sync('a');
    expect(await songIds(), ['1', '2', '3']);
    expect(sync.statuses['a']!.error, SourceErrorKind.unreachable);
    expect(sync.statuses['a']!.isRunning, isFalse);
  });

  test('server trả về rỗng thì giữ thư viện cũ', () async {
    server.pages = [
      LibraryPage(tracks: [track('1')]),
    ];
    await sync.sync('a');
    server.pages = const [];
    await sync.sync('a');
    expect(await songIds(), ['1']);
  });

  test('bài đã tải được giữ dù server đã xóa', () async {
    server.pages = [
      LibraryPage(albums: [album('al1')], tracks: [track('1'), track('2')]),
    ];
    await sync.sync('a');
    await db
        .into(db.downloads)
        .insert(
          DownloadsCompanion.insert(
            accountId: 'a',
            trackId: '1',
            status: 'done',
            addedAt: DateTime(2026),
          ),
        );
    server.pages = [
      LibraryPage(tracks: [track('9', albumId: 'other')]),
    ];
    await sync.sync('a');
    expect(await songIds(), ['1', '9']);
    expect(await library.watchAlbums().first, hasLength(1));
  });

  test('đồng bộ lại không làm mất lịch sử nghe của kệ đĩa', () async {
    server.pages = [
      LibraryPage(
        albums: [
          album('old', title: 'Old', added: DateTime(2020)),
          album('new', title: 'New', added: DateTime(2025)),
        ],
        tracks: [track('1', albumId: 'old')],
      ),
    ];
    await sync.sync('a');
    var shelf = await library.watchShelf(limit: 8).first;
    expect(shelf.first.key.id, 'new');
    await library.markAlbumPlayed(const MediaKey('a', 'old'), DateTime(2026));
    await sync.sync('a');
    shelf = await library.watchShelf(limit: 8).first;
    expect(shelf.first.key.id, 'old');
  });

  test('hai lệnh đồng bộ cùng lúc chỉ chạy một lần', () async {
    server.pages = [
      LibraryPage(tracks: [track('1')]),
    ];
    final first = sync.sync('a');
    expect(identical(first, sync.sync('a')), isTrue);
    await first;
    await sync.sync('a');
    expect(sync.statuses['a']!.songs, 1);
  });

  test('tìm không dấu, nhiều từ, ký tự đặc biệt', () async {
    server.pages = [
      LibraryPage(
        albums: [album('1', title: 'Đường Xa', artist: 'Mỹ Tâm')],
        tracks: [
          track('1', title: 'Hẹn Ước', artist: 'Mỹ Tâm', album: 'Đường Xa'),
          track('2', title: '100% Real', artist: 'Bee', album: 'Z'),
          track('3', title: 'Ước Mơ', artist: 'Bee', album: 'Z'),
        ],
      ),
    ];
    await sync.sync('a');
    var found = await library.search('my tam uoc');
    expect([for (final t in found.tracks) t.key.id], ['1']);
    expect((await library.search('duong')).albums.single.key.id, '1');
    expect((await library.search('tâm')).artists.single.name, 'Mỹ Tâm');
    expect(
      [for (final t in (await library.search('100%')).tracks) t.key.id],
      ['2'],
    );
    expect((await library.search('%')).tracks, hasLength(1));
    found = await library.search('uoc');
    expect(found.tracks.first.key.id, '3', reason: 'tên bắt đầu bằng từ khóa');
    expect((await library.search('  ')).isEmpty, isTrue);
  });

  test('10.000 bài: đồng bộ và tìm đủ nhanh', () async {
    server.pages = [
      for (var page = 0; page < 20; page++)
        LibraryPage(
          tracks: [
            for (var i = page * 500; i < page * 500 + 500; i++)
              track('$i', title: 'Song number $i', albumId: 'al${i ~/ 12}'),
          ],
        ),
    ];
    await sync.sync('a');
    final watch = Stopwatch()..start();
    final found = await library.search('number 9999');
    expect(found.tracks.single.key.id, '9999');
    expect(watch.elapsedMilliseconds, lessThan(200));
  });

  group('playlist', () {
    setUp(() async {
      server.pages = [
        LibraryPage(
          tracks: [
            for (var i = 0; i < 5; i++)
              track('$i', albumId: 'al$i', cover: 'c$i'),
          ],
        ),
      ];
      server.playlists['p1'] = ['2', 'gone', '0', '2', '1', '3'];
      server.names['p1'] = 'Sunday';
      await sync.sync('a');
    });
    const key = MediaKey('a', 'p1');

    test('giữ thứ tự của server và ghép bốn ảnh bìa', () async {
      final playlist = (await playlists.watchAll().first).single;
      expect(playlist.name, 'Sunday');
      expect(
        [for (final c in playlist.covers) c.coverId],
        ['c2', 'c0', 'c1', 'c3'],
      );
      final entries = await playlists.watchEntries(key).first;
      expect(
        [for (final e in entries) (e.position, e.track.key.id)],
        [(0, '2'), (2, '0'), (3, '2'), (4, '1'), (5, '3')],
      );
    });

    test('bỏ đúng bài khi có hai bài giống nhau', () async {
      final entries = await playlists.watchEntries(key).first;
      await playlists.removeEntry(key, entries[2]);
      expect(server.playlists['p1'], ['2', 'gone', '0', '1', '3']);
    });

    test('playlist đã đổi ở máy khác thì không xóa nhầm', () async {
      final entries = await playlists.watchEntries(key).first;
      server.playlists['p1'] = ['3', '2'];
      await expectLater(
        playlists.removeEntry(key, entries.first),
        throwsA(isA<SourceException>()),
      );
      expect(server.playlists['p1'], ['3', '2']);
      expect(await playlists.watchEntries(key).first, hasLength(2));
    });

    test('tạo, thêm, đổi tên, xóa', () async {
      final created = await playlists.create(
        'a',
        'New',
        tracks: const [MediaKey('a', '1'), MediaKey('b', '1')],
      );
      expect(server.playlists[created.id], ['1']);
      await playlists.addTracks(created, const [MediaKey('a', '4')]);
      expect(await playlists.watchEntries(created).first, hasLength(2));
      await playlists.rename(created, 'Newer');
      expect((await playlists.watch(created).first)!.name, 'Newer');
      await playlists.delete(created);
      expect(await playlists.watch(created).first, isNull);
      expect(await playlists.watchEntries(created).first, isEmpty);
    });
  });
}
