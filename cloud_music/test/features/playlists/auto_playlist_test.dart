import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/favourites/data/drift_favourite_repository.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/playlists/data/drift_auto_playlist_repository.dart';
import 'package:cloud_music/features/playlists/domain/entities/auto_playlist.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  final now = DateTime(2026, 7, 1);
  DateTime daysAgo(int days) => now.subtract(Duration(days: days));
  const local = MediaKey.localAccountId;
  late AppDatabase db;
  late DriftLibraryRepository library;
  late DriftAutoPlaylistRepository lists;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    library = DriftLibraryRepository(db);
    lists = DriftAutoPlaylistRepository(db);
  });
  tearDown(() => db.close());

  Future<List<String>> ids(AutoPlaylist list) async => [
    for (final t in await lists.watch(list, now: now).first) t.key.id,
  ];

  test('thư viện trống thì cả bốn danh sách đều trống', () async {
    for (final list in AutoPlaylist.values) {
      expect(await ids(list), isEmpty);
    }
    expect(await lists.watchFavouriteCount().first, 0);
  });

  test(
    'mới thêm: trong 30 ngày, mới nhất trước, thiếu ngày thì lấy của album',
    () async {
      await library.writePage(
        'a',
        1,
        albums: [
          album('al1'),
          album('al2', added: daysAgo(3)),
        ],
        tracks: [
          track('old', added: daysAgo(31)),
          track('week', added: daysAgo(7)),
          track('new', added: daysAgo(1)),
          track('album', albumId: 'al2'),
          track('unknown'),
        ],
      );
      expect(await ids(AutoPlaylist.recentlyAdded), ['new', 'album', 'week']);
    },
  );

  test(
    'nghe nhiều: cộng lượt trên máy và lượt server, không đếm hai lần',
    () async {
      await library.writePage(
        'a',
        1,
        albums: const [],
        tracks: [track('1', serverPlays: 3), track('2'), track('3')],
      );
      const one = MediaKey('a', '1');
      const two = MediaKey('a', '2');
      // Lượt đã gửi: server sẽ trả về trong lần đồng bộ sau.
      await lists.recordPlay(one, now, isOnServer: true);
      await lists.recordPlay(one, now, isOnServer: false);
      await lists.recordPlay(two, now, isOnServer: false);
      expect((await lists.playsOf(one)).plays, 5);
      expect(await ids(AutoPlaylist.mostPlayed), ['1', '2']);

      await library.writePage(
        'a',
        2,
        albums: const [],
        tracks: [track('1', serverPlays: 4), track('2')],
      );
      expect((await lists.playsOf(one)).plays, 5);
      expect((await lists.playsOf(two)).plays, 1);
    },
  );

  test('nghe nhiều chỉ lấy 50 bài', () async {
    await library.writePage(
      'a',
      1,
      albums: const [],
      tracks: [for (var i = 0; i < 60; i++) track('$i', serverPlays: i + 1)],
    );
    final top = await ids(AutoPlaylist.mostPlayed);
    expect(top, hasLength(50));
    expect(top.first, '59');
  });

  test(
    'lâu chưa nghe: nghe lâu nhất trước, rồi bài cũ chưa nghe lần nào',
    () async {
      await library.writePage(
        'a',
        1,
        albums: const [],
        tracks: [
          track('recent', added: daysAgo(900), serverPlayed: daysAgo(10)),
          track('year', added: daysAgo(900), serverPlayed: daysAgo(400)),
          track('half', added: daysAgo(900), serverPlayed: daysAgo(200)),
          track('never', added: daysAgo(300)),
          track('fresh', added: daysAgo(5)),
          track('again', added: daysAgo(900), serverPlayed: daysAgo(500)),
        ],
      );
      await lists.recordPlay(
        const MediaKey('a', 'again'),
        daysAgo(1),
        isOnServer: false,
      );
      expect(await ids(AutoPlaylist.notPlayedLately), [
        'year',
        'half',
        'never',
      ]);
    },
  );

  test('yêu thích: bài trong máy đứng riêng, còn sau khi quét lại', () async {
    final server = FakeServer();
    final favourites = DriftFavouriteRepository(
      db: db,
      sourceOf: (_) => server,
      now: () => now,
    );
    for (final account in ['a', local]) {
      await library.writePage(
        account,
        1,
        albums: const [],
        tracks: [
          track('1', account: account),
          track('2', account: account),
        ],
      );
    }
    await favourites.setFavourite(const MediaKey('a', '1'), isFavourite: true);
    await favourites.setFavourite(
      const MediaKey(local, '2'),
      isFavourite: true,
    );
    final keys = [
      for (final t
          in await lists.watch(AutoPlaylist.favourites, now: now).first)
        t.key,
    ];
    expect(keys, const [MediaKey(local, '2'), MediaKey('a', '1')]);

    // Tắt This phone thì bài biến khỏi danh sách; bật lại thì tim vẫn còn.
    await library.clear(local);
    expect(await lists.watchFavouriteCount().first, 1);
    await library.writePage(
      local,
      2,
      albums: const [],
      tracks: [track('2', account: local)],
    );
    expect(await lists.watchFavouriteCount().first, 2);
  });

  test('bài giống nhau: cùng ca sĩ trước, rồi cùng thể loại', () async {
    await library.writePage(
      'a',
      1,
      albums: [album('al1')],
      tracks: [
        track('1', genre: 'Folk'),
        track('2', genre: 'Rock'),
        track('3', artist: 'Juno Park', genre: 'folk'),
        track('4', artist: 'Juno Park', genre: 'Jazz'),
      ],
    );
    final first = (await library.tracksByKeys(const [MediaKey('a', '1')]))
        .single;
    expect(
      [for (final t in await library.similarTracks(first, limit: 9)) t.key.id],
      ['2', '3'],
    );
    expect((await library.artistOf(first))?.name, 'Mira Solen');
    expect(
      await library.artistOf(track('9', artist: 'X', albumId: null)),
      isNull,
    );
  });
}
