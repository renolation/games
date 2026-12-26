import 'dart:async';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/favourites/data/drift_favourite_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  const song = MediaKey('a', '1');
  const phoneSong = MediaKey(MediaKey.localAccountId, '1');
  late AppDatabase db;
  late FakeServer server;
  late DriftFavouriteRepository favourites;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer();
    favourites = DriftFavouriteRepository(
      db: db,
      sourceOf: (id) => id == 'a' ? server : null,
      now: () => DateTime(2026),
    );
  });
  tearDown(() => db.close());

  Future<Set<MediaKey>> keys() => favourites.watchKeys().first;

  test(
    'bài của server gắn sao trên server, bài trong máy chỉ lưu ở máy',
    () async {
      await favourites.setFavourite(song, isFavourite: true);
      await favourites.setFavourite(phoneSong, isFavourite: true);
      expect(await keys(), {song, phoneSong});
      expect(server.starCalls, [('1', true)]);

      await favourites.setFavourite(phoneSong, isFavourite: false);
      expect(await keys(), {song});
      expect(server.starCalls, hasLength(1));
    },
  );

  test(
    'server không tới được: hiện ngay, rồi trả lại như cũ và báo lỗi',
    () async {
      server.isReachable = false;
      final gate = Completer<void>();
      server.starGate = gate.future;
      final result = favourites.setFavourite(song, isFavourite: true);
      final check = expectLater(result, throwsA(isA<SourceException>()));
      await settle();
      expect(await keys(), {song});
      gate.complete();
      await check;
      expect(await keys(), isEmpty);
    },
  );

  test('bỏ thích mà lỗi thì tim vẫn còn', () async {
    await favourites.setFavourite(song, isFavourite: true);
    server.isReachable = false;
    await expectLater(
      favourites.setFavourite(song, isFavourite: false),
      throwsA(isA<SourceException>()),
    );
    expect(await keys(), {song});
  });

  test('bấm liên tục thì máy và server cùng theo lần cuối', () async {
    final gate = Completer<void>();
    server.starGate = gate.future;
    final taps = [
      for (final on in [true, false, true, false])
        favourites.setFavourite(song, isFavourite: on),
    ];
    await settle();
    gate.complete();
    await Future.wait(taps);
    expect(await keys(), isEmpty);
    expect(server.starred, isEmpty);
  });

  test('đồng bộ lấy theo server và không đụng bài trong máy', () async {
    await favourites.setFavourite(song, isFavourite: true);
    await favourites.setFavourite(phoneSong, isFavourite: true);
    server.starred
      ..clear()
      ..['2'] = DateTime(2025);
    await favourites.syncAccount('a');
    await favourites.syncAccount(MediaKey.localAccountId);
    expect(await keys(), {const MediaKey('a', '2'), phoneSong});
  });

  test('bấm tim giữa lúc đồng bộ thì không bị danh sách cũ ghi đè', () async {
    final gate = Completer<void>();
    server.starGate = gate.future;
    final sync = favourites.syncAccount('a');
    await settle();
    server.starGate = null;
    await favourites.setFavourite(song, isFavourite: true);
    gate.complete();
    await sync;
    expect(await keys(), {song});
  });
}
