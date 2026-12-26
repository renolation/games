import 'dart:io';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/lyrics/data/drift_lyrics_repository.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

LyricLine _line(int seconds, String text) =>
    LyricLine(text, start: Duration(seconds: seconds));

void main() {
  group('dòng đang hát', () {
    final lyrics = Lyrics.synced([
      _line(10, 'b'),
      _line(5, 'a'),
      _line(10, 'c'),
      _line(20, 'd'),
    ]);

    test('sắp theo giờ, trùng giờ thì giữ thứ tự gốc', () {
      expect(lyrics.lines.map((l) => l.text), ['a', 'b', 'c', 'd']);
    });

    test('tìm theo vị trí', () {
      for (final (seconds, index) in [
        (0, null),
        (4, null),
        (5, 0),
        (9, 0),
        (10, 2),
        (19, 2),
        (20, 3),
        (999, 3),
      ]) {
        expect(
          lyrics.indexAt(Duration(seconds: seconds)),
          index,
          reason: '$seconds',
        );
      }
    });

    test('lời thường và lời rỗng thì không có dòng nào', () {
      expect(Lyrics.plain(['a']).indexAt(const Duration(seconds: 9)), isNull);
      expect(Lyrics.synced([]).indexAt(Duration.zero), isNull);
    });
  });

  test('chọn bản lời: có thời gian trước, bỏ bản trống', () {
    final blank = Lyrics.synced([_line(1, ' ')]);
    final plain = Lyrics.plain(['x']);
    final synced = Lyrics.synced([_line(1, 'y')]);
    expect(Lyrics.pick([blank, plain, synced]), same(synced));
    expect(Lyrics.pick([blank, plain]), same(plain));
    expect(Lyrics.pick([blank]), isNull);
  });

  group('giữ trong máy', () {
    late AppDatabase db;
    late FakeServer server;
    late DateTime now;
    late DriftLyricsRepository repository;
    final song = track('1');
    final local = <String, Lyrics>{};

    setUp(() {
      local.clear();
      db = AppDatabase(NativeDatabase.memory());
      server = FakeServer();
      now = DateTime(2026);
      repository = DriftLyricsRepository(
        db: db,
        sourceOf: (_) => server,
        now: () => now,
        localLyrics: (id) async => local[id],
      );
    });
    tearDown(() => db.close());

    test('đã lấy thì offline vẫn xem được, đúng giờ từng dòng', () async {
      final lyrics = Lyrics.synced([_line(1, 'Một'), _line(3, '')]);
      server.lyrics['1'] = lyrics;
      await repository.prefetch(song);
      server.isReachable = false;
      final saved = (await repository.of(song))!;
      expect(saved.isSynced, isTrue);
      expect(saved.lines, lyrics.lines);
      expect(server.lyricsRequests, 1);
    });

    test('lỗi mạng không bị nhớ thành không có lời', () async {
      server.isReachable = false;
      await expectLater(repository.of(song), throwsA(isA<SourceException>()));
      await repository.prefetch(song);
      server
        ..isReachable = true
        ..lyrics['1'] = Lyrics.plain(['x']);
      expect((await repository.of(song))!.lines.single.text, 'x');
    });

    test('không có lời: một ngày sau mới hỏi lại', () async {
      expect(await repository.of(song), isNull);
      expect(await repository.of(song), isNull);
      expect(server.lyricsRequests, 1);

      now = now.add(const Duration(days: 2));
      server.isReachable = false;
      expect(await repository.of(song), isNull);
      server
        ..isReachable = true
        ..lyrics['1'] = Lyrics.plain(['x']);
      expect(await repository.of(song), isNotNull);
    });
  });

  test('nâng cấp từ bản chưa có lời: giữ nguyên thư viện và bài tải', () async {
    final directory = await Directory.systemTemp.createTemp('migration');
    final file = File('${directory.path}/library.sqlite');
    final old = AppDatabase(NativeDatabase(file));
    await DriftLibraryRepository(old)
        .writePage('a', 1, albums: [album('al1')], tracks: [track('1')]);
    await old
        .into(old.downloads)
        .insert(
          DownloadsCompanion.insert(
            accountId: 'a',
            trackId: '1',
            status: 'done',
            addedAt: DateTime(2026),
          ),
        );
    // Đưa file về đúng dạng của bản trước.
    for (final table in ['track_lyrics', 'favourites', 'play_stats']) {
      await old.customStatement('DROP TABLE $table');
    }
    for (final column in [
      old.tracks.genre,
      old.tracks.addedAt,
      old.tracks.trackGain,
      old.tracks.trackPeak,
      old.tracks.serverPlays,
      old.tracks.serverPlayedAt,
      old.tracks.path,
    ]) {
      await old.customStatement(
        'ALTER TABLE tracks DROP COLUMN ${column.name}',
      );
    }
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    expect(await db.select(db.tracks).get(), hasLength(1));
    expect(await db.select(db.albums).get(), hasLength(1));
    expect(await db.select(db.downloads).get(), hasLength(1));
    final server = FakeServer()..lyrics['1'] = Lyrics.plain(['x']);
    final repository = DriftLyricsRepository(
      db: db,
      sourceOf: (_) => server,
      now: () => DateTime(2026),
      localLyrics: (_) async => null,
    );
    expect(await repository.of(track('1')), isNotNull);
    await db.close();
    await directory.delete(recursive: true);
  });
}
