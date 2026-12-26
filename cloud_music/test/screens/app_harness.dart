import 'dart:io';
import 'dart:math';

import 'package:cloud_music/app/app.dart';
import 'package:cloud_music/core/core_di.dart';
import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/downloads/downloads_di.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/local_music/local_music_di.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/sound/domain/equalizer.dart';
import 'package:cloud_music/features/sound/domain/sound_settings.dart';
import 'package:cloud_music/features/sound/sound_di.dart';
import 'package:cloud_music/features/sources/domain/entities/credentials.dart';
import 'package:cloud_music/features/sources/domain/entities/server_account.dart';
import 'package:cloud_music/features/sources/domain/entities/server_info.dart';
import 'package:cloud_music/features/sources/domain/music_source.dart';
import 'package:cloud_music/features/sources/domain/repositories/account_repository.dart';
import 'package:cloud_music/features/sources/sources_di.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

class _Accounts implements AccountRepository {
  _Accounts(this.server, {required this.isConnected});

  final FakeServer server;
  final bool isConnected;

  @override
  List<ServerAccount> get accounts => [
    if (isConnected)
      ServerAccount(
        id: 'a',
        name: 'music.example.com',
        baseUrl: Uri.parse('https://music.example.com'),
        userName: 'mira',
        product: 'navidrome',
        lastSyncAt: DateTime(2026, 1, 1, 8),
      ),
  ];
  @override
  Stream<List<ServerAccount>> get changes => const Stream.empty();
  @override
  ServerSource? sourceOf(String accountId) =>
      isConnected && accountId == 'a' ? server : null;
  @override
  Future<ServerInfo> check(Uri baseUrl, Credentials credentials) =>
      server.ping();
  @override
  Future<ServerAccount> add(Uri baseUrl, Credentials credentials) async {
    await server.ping();
    return accounts.single;
  }

  @override
  Future<void> remove(String accountId) async {}
}

/// App thật chạy trên server, bộ phát và mạng giả.
class AppHarness {
  AppHarness(
    this.tester, {
    this.isConnected = true,
    this.theme = 'light',
    this.covers,
    this.fill,
    this.songMegabytes,
    this.sound = fullSound,
    this.web,
    FakeDevice? device,
  }) : device = device ?? FakeDevice();

  final WidgetTester tester;
  final bool isConnected;
  final String theme;

  /// Thư viện khác thay cho bộ mẫu có sẵn, dùng khi chụp ảnh cửa hàng.
  final Map<String, File>? covers;
  final Future<void> Function(DriftLibraryRepository, FakeServer)? fill;
  final int? songMegabytes;

  /// Như một máy Android thường gặp.
  static const fullSound = SoundCapabilities(
    equalizer: EqualizerLayout.tenBands,
    canBoost: true,
    canSkipSilence: true,
    canUseHighResolution: true,
  );
  final SoundCapabilities sound;

  /// Trả lời thay cho mạng. Null thì mọi địa chỉ trả một file nhạc giả.
  final Future<http.Response> Function(http.Request)? web;

  /// Nhạc và quyền của điện thoại giả.
  final FakeDevice device;

  final server = FakeServer();
  final engine = FakeEngine();
  final soundOutput = FakeSoundOutput();
  final soundFormat = FakeSoundFormat();
  final profilePicker = FakeProfilePicker();
  final network = FakeNetwork();
  late final AppDatabase db;
  late final ProviderContainer container;
  late final Directory directory;

  Future<void> start({
    Size size = const Size(390, 844),
    double text = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    await tester.runAsync(() async {
      await _loadFonts();
      directory = await Directory.systemTemp.createTemp('app');
      db = AppDatabase(NativeDatabase.memory());
      if (isConnected) await _fill();
    });
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(
          MemoryStore({'settings.theme': theme}),
        ),
        databaseProvider.overrideWithValue(db),
        networkMonitorProvider.overrideWithValue(network),
        httpClientProvider.overrideWithValue(
          web != null
              ? MockClient(web!)
              : MockClient.streaming(
                  (_, _) async => http.StreamedResponse(
                    songMegabytes == null
                        ? Stream.value(List.filled(1000, 1))
                        : Stream.fromIterable(
                            List.filled(songMegabytes!, _megabyte),
                          ),
                    200,
                    contentLength: songMegabytes == null
                        ? 1000
                        : songMegabytes! * _megabyte.length,
                    headers: {'content-type': 'audio/flac'},
                  ),
                ),
        ),
        supportDirectoryProvider.overrideWithValue(directory),
        coverRepositoryProvider.overrideWithValue(
          FakeCovers(
            covers ??
                {
                  for (final name in _covers)
                    name: File('test/screens/covers/$name.png'),
                },
          ),
        ),
        accountRepositoryProvider.overrideWithValue(
          _Accounts(server, isConnected: isConnected),
        ),
        localMusicDeviceProvider.overrideWithValue(device),
        audioEngineProvider.overrideWithValue(engine),
        soundCapabilitiesProvider.overrideWithValue(sound),
        soundOutputProvider.overrideWithValue(soundOutput),
        soundFormatProvider.overrideWithValue(soundFormat),
        profileFilePickerProvider.overrideWithValue(profilePicker),
        clockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 9)),
        randomProvider.overrideWithValue(Random(1)),
      ],
    );
    container.listen(soundSyncProvider, (_, _) {});
    await tester.runAsync(() => container.read(fileDownloadsProvider).start());
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MusicApp()),
    );
    await settleAll();
  }

  /// Dữ liệu đến từ cơ sở dữ liệu và file thật, nên cần chạy ngoài đồng hồ giả.
  Future<void> settleAll() async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await settleAll();
  }

  Future<void> stop() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      container.dispose();
      await settle();
      await db.close();
      await directory.delete(recursive: true);
    });
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  }

  static final _megabyte = Uint8List(1024 * 1024);
  static const _covers = ['harbour', 'slow', 'night', 'glass', 'red', 'paper'];
  static const _albums = [
    ('Harbour Lights', 'Mira Solen', 2019),
    ('Slow Engine', 'Juno Park', 2021),
    ('Night Ferry', 'Odd Harbor', 2017),
    ('Glass Garden', 'Ada Voss', 2022),
    ('Red Letter Days', 'Common Field', 2015),
    ('Paper Planets', 'The Low Tides', 2020),
  ];
  static const _titles = [
    'Lanterns',
    'Last Boat Home',
    'Salt on the Rail',
    'Pilot Book',
    'Tidewater',
    'Low Bridge',
  ];

  Future<void> _fill() async {
    final library = DriftLibraryRepository(db);
    if (fill case final fill?) return fill(library, server);
    // Hơn 12 album để có cả hai mục mới thêm và tất cả.
    await library.writePage(
      'a',
      1,
      albums: [
        for (var i = 0; i < 18; i++)
          album(
            '$i',
            title: i < 6 ? _albums[i].$1 : '${_albums[i % 6].$1} ${i ~/ 6 + 1}',
            artist: _albums[i % 6].$2,
            year: _albums[i % 6].$3 + i ~/ 6,
            cover: _covers[i % 6],
            added: DateTime(2025, 12, 30 - i),
          ),
      ],
      tracks: [
        for (var i = 0; i < 18; i++)
          for (var n = 0; n < 6; n++)
            track(
              '$i-$n',
              title: _titles[n],
              artist: _albums[i % 6].$2,
              album: _albums[i % 6].$1,
              albumId: '$i',
              disc: n < 4 ? 1 : 2,
              no: n < 4 ? n + 1 : n - 3,
              seconds: 228 + n * 31,
              cover: _covers[i % 6],
              suffix: 'flac',
              bitDepth: 24,
              sampleRate: 96000,
              genre: i.isEven ? 'Folk' : 'Rock',
              gain: -7,
              serverPlays: i < 3 ? 9 - n : null,
              serverPlayed: i < 3 ? DateTime(2025, 12 - n) : null,
            ),
      ],
    );
    server.playlists.addAll({
      'p1': ['0-1', '1-0', '2-2', '5-1', '3-0', '4-3', '0-0'],
      'p2': ['3-0', '5-0', '4-0', '0-1'],
    });
    server.names.addAll({'p1': 'Sunday drive', 'p2': 'Kitchen'});
  }

  static Future<void> _loadFonts() async {
    Future<ByteData> read(String path) async =>
        ByteData.sublistView(await File(path).readAsBytes());
    await (FontLoader(
      'Figtree',
    )..addFont(read('assets/fonts/Figtree.ttf'))).load();
    final root = Platform.environment['FLUTTER_ROOT'];
    final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(read(icons.path))).load();
    }
  }
}
