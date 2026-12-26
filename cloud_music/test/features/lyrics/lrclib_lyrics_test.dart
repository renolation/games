import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/lyrics/data/lrclib_lyrics.dart';
import 'package:cloud_music/features/lyrics/data/lyrics_cache.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/lyrics/domain/online_lyrics.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fakes.dart';

http.Response _json(Map<String, Object?> body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

http.Response _wait(int code, String after) =>
    http.Response('busy', code, headers: {'retry-after': after});

void main() {
  late AppDatabase db;
  late DateTime now;
  late List<http.BaseRequest> requests;
  late List<http.Response Function()> answers;
  late List<Duration> waits;
  late MemoryStore store;

  LrclibLyrics create() => LrclibLyrics(
    http: MockClient((request) async {
      requests.add(request);
      return answers.removeAt(0)();
    }),
    cache: LyricsCache(db),
    store: store,
    random: Random(1),
    now: () => now,
    wait: (time) async => waits.add(time),
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2026, 1, 1, 12);
    requests = [];
    answers = [];
    waits = [];
    store = MemoryStore();
  });
  tearDown(() => db.close());

  final song = track(
    '1',
    title: 'Đêm & ngày',
    artist: 'Mira Solen',
    album: 'Harbour',
  );
  Future<Lyrics?> find(LrclibLyrics from, [Track? of]) =>
      from.find(of ?? song, isWanted: () => true);

  test('chỉ gửi bốn thông tin, lời có giờ thắng, rồi giữ lại', () async {
    answers.add(
      () => _json({
        'instrumental': false,
        'plainLyrics': 'Một',
        'syncedLyrics': '[00:01.00] Một\n[00:02.50] Hai',
      }),
    );
    final lyrics = (await find(create()))!;
    expect(lyrics.isSynced, isTrue);
    expect(lyrics.lines.last.start, const Duration(milliseconds: 2500));

    final request = requests.single;
    expect(request.url.host, 'lrclib.net');
    expect(request.url.scheme, 'https');
    expect(request.url.queryParameters, {
      'track_name': 'Đêm & ngày',
      'artist_name': 'Mira Solen',
      'album_name': 'Harbour',
      'duration': '${song.duration.inSeconds}',
    });
    expect(request.headers.keys.map((k) => k.toLowerCase()), ['user-agent']);
    expect(request.headers.values.single, isNot(contains('@')));

    // Bản ở máy và bản trên server của cùng bài chỉ hỏi một lần.
    expect((await find(create()))!.lines, lyrics.lines);
    expect(requests, hasLength(1));
  });

  test('không có lời: bảy ngày sau mới hỏi lại', () async {
    answers = [
      () => http.Response('{"name":"TrackNotFound"}', 404),
      () => _json({'instrumental': true, 'plainLyrics': null}),
      () => _json({'plainLyrics': 'x'}),
    ];
    final lrclib = create();
    expect(await find(lrclib), isNull);
    expect(await find(lrclib), isNull);
    expect(requests, hasLength(1));
    now = now.add(const Duration(days: 8));
    expect(await find(lrclib), isNull);
    now = now.add(const Duration(days: 8));
    expect((await find(lrclib))!.lines.single.text, 'x');
  });

  test(
    'thiếu tên bài hoặc ca sĩ, hay không còn cần, thì không gửi gì',
    () async {
      final lrclib = create();
      expect(await find(lrclib, track('2', artist: '')), isNull);
      expect(await lrclib.find(song, isWanted: () => false), isNull);
      expect(requests, isEmpty);
      // Chưa hỏi thì không được nhớ thành "không có lời".
      answers.add(() => _json({'plainLyrics': 'x'}));
      expect(await find(lrclib), isNotNull);
    },
  );

  test('bảo chờ một giây thì chờ rồi hỏi lại đúng một lần', () async {
    answers = [
      () => _wait(503, '1'),
      () => _json({'plainLyrics': 'x'}),
    ];
    expect(await find(create()), isNotNull);
    expect(waits.first.inMilliseconds, inInclusiveRange(1000, 1300));
  });

  test(
    'bảo chờ lâu thì không gửi gì cho tới khi hết giờ, kể cả mở lại app',
    () async {
      answers = [
        () => _wait(429, '120'),
        () => _json({'plainLyrics': 'x'}),
      ];
      await expectLater(find(create()), throwsA(isA<LyricsServiceBusy>()));
      now = now.add(const Duration(seconds: 119));
      await expectLater(find(create()), throwsA(isA<LyricsServiceBusy>()));
      expect(requests, hasLength(1));
      now = now.add(const Duration(seconds: 60));
      expect(await find(create()), isNotNull);
    },
  );

  test('ngày giờ và chữ lạ trong Retry-After', () async {
    final at = HttpDate.format(now.add(const Duration(minutes: 5)));
    answers = [
      () => _wait(429, at),
      () => _wait(429, 'soon'),
      () => _json({'plainLyrics': 'x'}),
    ];
    await expectLater(find(create()), throwsA(isA<LyricsServiceBusy>()));
    now = now.add(const Duration(minutes: 4));
    await expectLater(find(create()), throwsA(isA<LyricsServiceBusy>()));
    now = now.add(const Duration(minutes: 3));
    await expectLater(find(create()), throwsA(isA<LyricsServiceBusy>()));
    expect(requests, hasLength(2));
    now = now.add(const Duration(minutes: 2));
    expect(await find(create()), isNotNull);
  });

  test('offline, lỗi server hay trả lời lạ thì báo lỗi, không nhớ', () async {
    answers = [
      () => throw const SocketException('offline'),
      () => http.Response('oops', 500),
      () => http.Response('<html>', 200),
      () => _json({'plainLyrics': 'x'}),
    ];
    final lrclib = create();
    for (var i = 0; i < 3; i++) {
      await expectLater(find(lrclib), throwsException);
    }
    expect(await find(lrclib), isNotNull);
  });

  test('hai bài hỏi lần lượt, có nghỉ ở giữa', () async {
    answers = [
      () => _json({'plainLyrics': 'a'}),
      () => _json({'plainLyrics': 'b'}),
    ];
    final lrclib = create();
    await (
      find(lrclib),
      find(lrclib, track('2', title: 'Other', artist: 'B')),
    ).wait;
    expect(requests, hasLength(2));
    expect(waits.first, const Duration(milliseconds: 300));
  });
}
