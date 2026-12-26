import 'dart:async';
import 'dart:io';

import 'package:cloud_music/core/core_di.dart';
import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/library/library_di.dart';
import 'package:cloud_music/features/local_music/domain/local_music_device.dart';
import 'package:cloud_music/features/local_music/local_music_di.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/playlists/playlists_di.dart';
import 'package:cloud_music/features/sources/domain/entities/server_account.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:cloud_music/features/sources/domain/music_source.dart';
import 'package:cloud_music/features/sources/domain/repositories/account_repository.dart';
import 'package:cloud_music/features/sources/sources_di.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fakes.dart';

class _Accounts extends Mock implements AccountRepository {}

const _local = MediaKey.localAccountId;

void main() {
  late AppDatabase db;
  late FakeDevice device;
  late FakeEngine engine;
  late MemoryStore store;
  late ProviderContainer container;

  void open({bool hasServer = false}) {
    final accounts = _Accounts();
    when(() => accounts.accounts).thenReturn([
      if (hasServer)
        ServerAccount(
          id: 'a',
          name: 'x',
          baseUrl: Uri.parse('https://x'),
          userName: 'mira',
          product: 'navidrome',
        ),
    ]);
    when(() => accounts.changes).thenAnswer((_) => const Stream.empty());
    final server = FakeServer();
    ServerSource? sourceOf(Invocation call) =>
        hasServer && call.positionalArguments.single == 'a' ? server : null;
    when(() => accounts.sourceOf(any())).thenAnswer(sourceOf);
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(db),
        networkMonitorProvider.overrideWithValue(FakeNetwork()),
        coverRepositoryProvider.overrideWithValue(FakeCovers()),
        accountRepositoryProvider.overrideWithValue(accounts),
        localMusicDeviceProvider.overrideWithValue(device),
        audioEngineProvider.overrideWithValue(engine),
        supportDirectoryProvider.overrideWithValue(Directory.systemTemp),
        httpClientProvider.overrideWithValue(
          MockClient((_) async => http.Response('', 404)),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026)),
      ],
    );
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    device = FakeDevice(files: [localSong('1'), localSong('2')]);
    engine = FakeEngine();
    store = MemoryStore();
  });
  tearDown(() async {
    container.dispose();
    await settle();
    await db.close();
  });

  LocalMusicNotifier notifier() => container.read(localMusicProvider.notifier);
  Future<List<String>> songIds() async => [
    for (final t
        in await container.read(libraryRepositoryProvider).watchSongs().first)
      '${t.key.accountId}:${t.key.id}',
  ]..sort();

  test('người mới: hỏi quyền một lần rồi quét', () async {
    device.current = MusicAccess.denied;
    open();
    expect(container.read(localMusicProvider).isEnabled, isTrue);
    await notifier().start();
    expect(device.requests, 1);
    expect(await songIds(), ['local:1', 'local:2']);
    expect(container.read(localMusicProvider).lastScanAt, DateTime(2026));
  });

  test('từ chối thì lần mở sau không tự hỏi lại', () async {
    device
      ..current = MusicAccess.denied
      ..answer = MusicAccess.denied;
    open();
    await notifier().start();
    expect(container.read(localMusicProvider).needsAccess, isTrue);
    container.dispose();
    open();
    await notifier().start();
    expect(device.requests, 1);
    expect(device.scans, 0);
  });

  test('bị chặn hẳn thì mở cài đặt, quay lại có quyền thì quét', () async {
    device.current = MusicAccess.blocked;
    store.write('local.asked', true);
    open();
    await notifier().start();
    await notifier().allow();
    expect((device.requests, device.settingsOpened), (0, 1));
    device.current = MusicAccess.granted;
    await notifier().resume();
    expect(await songIds(), hasLength(2));
  });

  test('đã có server thì mặc định tắt, không hỏi quyền', () async {
    device.current = MusicAccess.denied;
    open(hasServer: true);
    await notifier().start();
    expect(container.read(localMusicProvider).isEnabled, isFalse);
    expect((device.requests, device.scans), (0, 0));
    // Gỡ server về sau không tự bật lại.
    container.dispose();
    open();
    expect(container.read(localMusicProvider).isEnabled, isFalse);
  });

  test('chỉ quét lại khi có gì đổi, trừ khi tự bấm', () async {
    open();
    await notifier().start();
    await notifier().resume();
    expect(device.scans, 1);
    device.files = [localSong('2'), localSong('3')];
    await notifier().resume();
    expect(device.scans, 2);
    expect(await songIds(), ['local:2', 'local:3']);
    await notifier().scan();
    expect(device.scans, 3);
  });

  test('xóa hết nhạc thì thư viện trống theo', () async {
    open();
    await notifier().start();
    device.files = [];
    await notifier().resume();
    expect(await songIds(), isEmpty);
  });

  test('mất quyền hoặc quét lỗi thì không xóa gì', () async {
    open();
    await notifier().start();
    device
      ..files = []
      ..failure = SourceErrorKind.phoneScan;
    await notifier().scan();
    expect(await songIds(), hasLength(2));
    expect(
      container.read(librarySyncProvider).statuses[_local]!.error,
      SourceErrorKind.phoneScan,
    );
    device
      ..failure = null
      ..current = MusicAccess.denied;
    await notifier().resume();
    await notifier().scan();
    expect(await songIds(), hasLength(2));
  });

  test('tắt công tắc: bỏ bài khỏi thư viện, dừng nhạc, giữ playlist', () async {
    open();
    await notifier().start();
    final library = container.read(libraryRepositoryProvider);
    final playlists = container.read(playlistRepositoryProvider);
    final songs = await library.watchSongs().first;
    final key = await playlists.create(
      _local,
      'Trip',
      tracks: [for (final song in songs) song.key],
    );
    final player = container.read(playbackControllerProvider);
    await player.playTracks(songs);
    expect(engine.loads.single.source.scheme, 'content');

    await notifier().setEnabled(enabled: false);
    expect(await songIds(), isEmpty);
    expect(player.state.queue.isEmpty, isTrue);
    expect(container.read(localMusicProvider).lastScanAt, isNull);
    expect((await playlists.watchAll().first).single.name, 'Trip');

    await notifier().setEnabled(enabled: true);
    expect(await songIds(), hasLength(2));
    expect(await playlists.watchEntries(key).first, hasLength(2));
  });

  test('tắt giữa lúc đang quét thì không còn bài nào sót lại', () async {
    open();
    final gate = Completer<void>();
    device.gate = gate.future;
    final scan = notifier().start();
    await settle();
    final off = notifier().setEnabled(enabled: false);
    await settle();
    gate.complete();
    await (scan, off).wait;
    expect(await songIds(), isEmpty);
    expect(container.read(librarySyncProvider).statuses[_local], isNull);
    expect(container.read(localMusicProvider).lastScanAt, isNull);
  });

  group('playlist trong máy', () {
    Future<List<String>> entries(MediaKey key) async => [
      for (final e
          in await container
              .read(playlistRepositoryProvider)
              .watchEntries(key)
              .first)
        e.track.key.id,
    ];

    test('tạo, thêm, bỏ, đổi tên, xóa mà không cần server', () async {
      open();
      await notifier().start();
      final playlists = container.read(playlistRepositoryProvider);
      const one = MediaKey(_local, '1');
      const two = MediaKey(_local, '2');
      final key = await playlists.create(_local, 'Trip', tracks: [one]);
      // Bài của server bị bỏ ra.
      await playlists.addTracks(key, [two, const MediaKey('a', '9'), one]);
      expect(await entries(key), ['1', '2', '1']);
      var playlist = (await playlists.watchAll().first).single;
      expect(playlist.songCount, 3);
      expect(playlist.duration, const Duration(seconds: 600));

      final first = (await playlists.watchEntries(key).first).first;
      await playlists.removeEntry(key, first);
      await playlists.addTracks(key, [two]);
      expect(await entries(key), ['2', '1', '2']);

      await playlists.rename(key, 'Road');
      final other = await playlists.create(_local, 'Second');
      expect(other, isNot(key));
      await playlists.delete(key);
      playlist = (await playlists.watchAll().first).single;
      expect((playlist.key, playlist.name), (other, 'Second'));
    });

    test('file mất thì số bài giảm, file về thì hiện lại đúng chỗ', () async {
      open();
      await notifier().start();
      final playlists = container.read(playlistRepositoryProvider);
      final key = await playlists.create(
        _local,
        'Trip',
        tracks: const [MediaKey(_local, '1'), MediaKey(_local, '2')],
      );
      device.files = [localSong('2')];
      await notifier().resume();
      expect(await entries(key), ['2']);
      expect((await playlists.watchAll().first).single.songCount, 1);
      device.files = [localSong('1'), localSong('2')];
      await notifier().resume();
      expect(await entries(key), ['1', '2']);
    });
  });
}
