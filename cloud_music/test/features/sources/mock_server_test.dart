import 'dart:convert';
import 'dart:io';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/downloads/data/file_download_repository.dart';
import 'package:cloud_music/features/downloads/domain/download_item.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/favourites/data/drift_favourite_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/library/domain/library_sync.dart';
import 'package:cloud_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:cloud_music/features/sources/data/subsonic_client.dart';
import 'package:cloud_music/features/sources/data/subsonic_source.dart';
import 'package:cloud_music/features/sources/domain/entities/credentials.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fakes.dart';

/// Nối thật qua HTTP với server giả: đăng nhập, đồng bộ, tải file.
void main() {
  test('đăng nhập, đồng bộ, playlist và tải qua mạng thật', () async {
    const port = 45331;
    final dart = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/dart-sdk/bin/dart',
    );
    final server = await Process.start(dart.path, [
      'run',
      'tool/mock_server.dart',
      '$port',
      '100',
    ]);
    addTearDown(server.kill);
    await server.stdout
        .transform(utf8.decoder)
        .firstWhere((line) => line.contains('Mock server'));

    final client = http.Client();
    final db = AppDatabase(NativeDatabase.memory());
    final directory = await Directory.systemTemp.createTemp('mock');
    SubsonicSource source(String password) => SubsonicSource(
      accountId: 'a',
      client: SubsonicClient(
        baseUrl: Uri.parse('http://localhost:$port'),
        credentials: PasswordCredentials(userName: 'demo', password: password),
        http: client,
      ),
    );
    await expectLater(
      source('wrong').ping(),
      throwsA(
        isA<SourceException>().having(
          (e) => e.kind,
          'kind',
          SourceErrorKind.credentials,
        ),
      ),
    );

    final real = source('demo');
    final library = DriftLibraryRepository(db);
    final playlists = DriftPlaylistRepository(db: db, sourceOf: (_) => real);
    final favourites = DriftFavouriteRepository(
      db: db,
      sourceOf: (_) => real,
      now: () => DateTime(2026),
    );
    final sync = LibrarySync(
      sourceOf: (_) => real,
      writer: library,
      syncFavourites: favourites.syncAccount,
      syncPlaylists: playlists.syncAccount,
      now: () => DateTime(2026),
    );
    await sync.sync('a');
    expect(sync.statuses['a']!.error, isNull);
    final songs = await library.watchSongs().first;
    expect(songs, hasLength(800));
    expect(await library.watchAlbums().first, hasLength(100));
    expect((await playlists.watchAll().first).single.name, 'Demo playlist');

    // Gắn và bỏ sao đi hết một vòng qua server.
    const starred = MediaKey('a', 's5');
    expect(await favourites.watchKeys().first, {const MediaKey('a', 's2')});
    await favourites.setFavourite(starred, isFavourite: true);
    await favourites.setFavourite(
      const MediaKey('a', 's2'),
      isFavourite: false,
    );
    await favourites.syncAccount('a');
    expect(await favourites.watchKeys().first, {starred});
    final first = songs.firstWhere((t) => t.key.id == 's0');
    expect((first.genre, first.gain, first.serverPlays), ('Tones', -6.5, 12));

    final lyrics = [
      for (final song in songs)
        if (song.key.id case 's0' || 's1' || 's2')
          (song.key.id, await real.fetchLyrics(song)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    expect(lyrics.map((l) => l.$2?.isSynced), [true, false, null]);

    final downloads = FileDownloadRepository(
      db: db,
      directory: directory,
      http: client,
      network: FakeNetwork(),
      sourceOf: (_) => real,
      isWifiOnly: () => true,
      now: () => DateTime(2026),
    );
    await downloads.start();
    await downloads.add([songs.first]);
    await downloads.watchAll().firstWhere(
      (items) => items.singleOrNull?.status == DownloadStatus.done,
    );
    final file = File.fromUri((await downloads.localFile(songs.first.key))!);
    expect(file.lengthSync(), songs.first.sizeBytes);

    await downloads.dispose();
    await db.close();
    client.close();
    await directory.delete(recursive: true);
  });
}
