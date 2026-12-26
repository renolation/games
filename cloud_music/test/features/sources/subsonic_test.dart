import 'dart:convert';
import 'dart:io';

import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/sources/data/subsonic_client.dart';
import 'package:cloud_music/features/sources/data/subsonic_source.dart';
import 'package:cloud_music/features/sources/domain/entities/credentials.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:cloud_music/features/sources/domain/server_address.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fakes.dart';

typedef Handler = Object? Function(Uri uri);

http.Response _ok(Map<String, Object?> body) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'subsonic-response': {
        'status': 'ok',
        'version': '1.16.1',
        'type': 'navidrome',
        'openSubsonic': true,
        ...body,
      },
    }),
  ),
  200,
);

http.Response _failed(int code) => http.Response(
  jsonEncode({
    'subsonic-response': {
      'status': 'failed',
      'error': {'code': code, 'message': 'no'},
    },
  }),
  200,
);

void main() {
  const password = 'sésame & secret';
  late List<Uri> calls;

  SubsonicSource source(
    http.Response Function(Uri uri) handler, {
    Credentials credentials = const PasswordCredentials(
      userName: 'mira',
      password: password,
    ),
  }) {
    calls = [];
    return SubsonicSource(
      accountId: 'a',
      client: SubsonicClient(
        baseUrl: Uri.parse('https://home.example/music'),
        credentials: credentials,
        http: MockClient((request) async {
          calls.add(request.url);
          return handler(request.url);
        }),
      ),
    );
  }

  Matcher throwsKind(SourceErrorKind kind) =>
      throwsA(isA<SourceException>().having((e) => e.kind, 'kind', kind));

  group('đăng nhập', () {
    test('gửi token, không bao giờ gửi mật khẩu', () async {
      final s = source((_) => _ok({}));
      await s.ping();
      await s.ping();
      final query = calls.first.queryParameters;
      expect(calls.first.path, '/music/rest/ping.view');
      expect(query['u'], 'mira');
      expect(query['s']!.length, greaterThanOrEqualTo(6));
      expect(
        query['t'],
        md5.convert(utf8.encode('$password${query['s']}')).toString(),
      );
      expect(query.keys, containsAll(['v', 'c', 'f']));
      expect(query, isNot(contains('p')));
      expect(
        calls[0].queryParameters['s'],
        isNot(calls[1].queryParameters['s']),
      );
    });

    test('API key đi một mình', () async {
      final s = source(
        (_) => _ok({}),
        credentials: const ApiKeyCredentials('k'),
      );
      await s.ping();
      final query = calls.single.queryParameters;
      expect(query['apiKey'], 'k');
      for (final key in ['u', 'p', 't', 's']) {
        expect(query, isNot(contains(key)));
      }
    });

    test('mã lỗi của server', () async {
      for (final (code, kind) in [
        (40, SourceErrorKind.credentials),
        (41, SourceErrorKind.tokenUnsupported),
        (44, SourceErrorKind.apiKey),
        (50, SourceErrorKind.notAllowed),
        (70, SourceErrorKind.notFound),
        (30, SourceErrorKind.unsupportedVersion),
        (0, SourceErrorKind.server),
      ]) {
        await expectLater(
          source((_) => _failed(code)).ping(),
          throwsKind(kind),
        );
      }
    });

    test('lỗi mạng, chứng chỉ, và trang không phải Subsonic', () async {
      await expectLater(
        source((_) => throw const SocketException('x')).ping(),
        throwsKind(SourceErrorKind.unreachable),
      );
      await expectLater(
        source((_) => throw const HandshakeException('x')).ping(),
        throwsKind(SourceErrorKind.certificate),
      );
      await expectLater(
        source((_) => http.Response('<html></html>', 200)).ping(),
        throwsKind(SourceErrorKind.notSubsonic),
      );
      await expectLater(
        source((_) => http.Response('<html></html>', 502)).ping(),
        throwsKind(SourceErrorKind.unreachable),
      );
    });

    test('không để lộ mật khẩu, token hay API key ra log', () async {
      final log = StringBuffer();
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.writeln(message);
      addTearDown(() => debugPrint = original);
      const credentials = [
        PasswordCredentials(userName: 'mira', password: password),
        ApiKeyCredentials('top-key'),
      ];
      for (final c in credentials) {
        try {
          await source(
            (uri) => throw http.ClientException('failed', uri),
            credentials: c,
          ).ping();
        } on SourceException catch (error) {
          log
            ..writeln(error)
            ..writeln(c);
        }
      }
      expect(log.toString(), isNotEmpty);
      for (final secret in [password, 'top-key', 't=', 's=', 'apiKey=']) {
        expect(log.toString(), isNot(contains(secret)));
      }
    });
  });

  group('thư viện', () {
    test('đọc đủ các trang và mọi trường', () async {
      final s = source((uri) {
        final songOffset = int.parse(uri.queryParameters['songOffset']!);
        final albumOffset = int.parse(uri.queryParameters['albumOffset']!);
        return _ok({
          'searchResult3': {
            if (albumOffset == 0)
              'album': [
                {
                  'id': 'al1',
                  'name': 'Đêm',
                  'artist': 'Mira',
                  'year': 2019,
                  'coverArt': 'c1',
                  'created': '2024-01-02T03:04:05Z',
                },
              ],
            if (songOffset < 700)
              'song': [
                for (var i = songOffset; i < 700 && i < songOffset + 500; i++)
                  {
                    'id': 's$i',
                    'title': 'Bài $i',
                    'albumId': 'al1',
                    'album': 'Đêm',
                    'artist': 'Mira',
                    'track': i,
                    'discNumber': 2,
                    'duration': 180,
                    'size': 1234,
                    'suffix': 'flac',
                    'bitDepth': 24,
                    'samplingRate': 96000,
                  },
              ],
          },
        });
      });
      final pages = await s.fetchLibrary().toList();
      final tracks = [for (final p in pages) ...p.tracks];
      expect(tracks, hasLength(700));
      expect(tracks.map((t) => t.key).toSet(), hasLength(700));
      expect(tracks[1].title, 'Bài 1');
      expect(tracks[1].discNo, 2);
      expect(tracks[1].sizeBytes, 1234);
      expect(tracks[1].quality, 'FLAC 24-bit / 96 kHz');
      final album = pages.first.albums.single;
      expect((album.title, album.year), ('Đêm', 2019));
      expect(album.addedAt, DateTime.utc(2024, 1, 2, 3, 4, 5));
    });

    test(
      'Subsonic cũ: đi vòng qua danh sách album, chấp nhận thiếu trường',
      () async {
        http.Response handler(Uri uri) => switch (uri.pathSegments.last) {
          'search3.view' => _failed(10),
          'getAlbumList2.view' => _ok({
            'albumList2': {
              // Một phần tử thì server cũ trả về object thay vì danh sách.
              'album': {'id': 5, 'name': 'Old'},
            },
          }),
          _ => _ok({
            'album': {
              'id': 5,
              'name': 'Old',
              'song': {'id': 9, 'title': 'One', 'isDir': false},
            },
          }),
        };
        final pages = await source(handler).fetchLibrary().toList();
        final Track one = pages.single.tracks.single;
        expect(one.key.id, '9');
        expect(one.quality, isNull);
        expect(one.artist, '');
        expect(one.sizeBytes, isNull);
      },
    );

    test('lỗi giữa chừng thì ném ra, không kết thúc như đã đủ', () async {
      final s = source(
        (uri) => uri.queryParameters['songOffset'] == '0'
            ? _ok({
                'searchResult3': {
                  'song': [
                    {'id': '1', 'title': 'x'},
                  ],
                },
              })
            : throw const SocketException('x'),
      );
      await expectLater(
        s.fetchLibrary().toList(),
        throwsKind(SourceErrorKind.unreachable),
      );
    });

    test('thư viện trống', () async {
      final s = source((_) => _ok({}));
      expect(await s.fetchLibrary().toList(), isEmpty);
    });
  });

  test(
    'playlist: chia nhỏ danh sách bài, chỉ đọc khi của người khác',
    () async {
      final s = source(
        (uri) => _ok({
          'playlist': {'id': 'p1', 'name': 'x', 'owner': 'someone'},
        }),
      );
      await s.createPlaylist('Lái xe', [for (var i = 0; i < 250; i++) '$i']);
      expect(calls.map((c) => c.pathSegments.last), [
        'createPlaylist.view',
        'updatePlaylist.view',
        'updatePlaylist.view',
      ]);
      expect(calls[0].queryParametersAll['songId'], hasLength(100));
      expect(calls[2].queryParametersAll['songIdToAdd'], hasLength(50));
      expect((await s.fetchPlaylist('p1')).readOnly, isTrue);
    },
  );

  group('lời bài hát', () {
    http.Response structured(List<Object?> entries) => _ok({
      'lyricsList': {'structuredLyrics': entries},
    });
    final song = track('7', title: 'Lanterns', artist: 'Mira');

    test('ưu tiên bản có thời gian, offset dương là hiện sớm hơn', () async {
      final s = source(
        (_) => structured([
          {
            'lang': 'xxx',
            'synced': false,
            'line': [
              {'value': 'plain'},
            ],
          },
          {
            'lang': 'eng',
            'synced': true,
            'offset': 500,
            'line': [
              {'start': 3000, 'value': 'two'},
              {'start': 200, 'value': 'one'},
              {'start': 4000},
            ],
          },
        ]),
      );
      expect((await s.fetchLyrics(song))!.lines, const [
        LyricLine('one'),
        LyricLine('two', start: Duration(milliseconds: 2500)),
        LyricLine('', start: Duration(milliseconds: 3500)),
      ]);
      expect(calls.single.queryParameters['id'], '7');
    });

    test('thiếu giờ ở một dòng thì coi là lời thường', () async {
      final s = source(
        (_) => structured([
          {
            'synced': true,
            'line': [
              {'start': 1, 'value': 'a'},
              {'value': 'b'},
            ],
          },
        ]),
      );
      final lyrics = (await s.fetchLyrics(song))!;
      expect(lyrics.isSynced, isFalse);
      expect(lyrics.lines.map((l) => l.text), ['a', 'b']);
    });

    test('server trả rỗng là không có lời, không hỏi thêm', () async {
      for (final body in <Map<String, Object?>>[
        {'lyricsList': <String, Object?>{}},
        {},
        {
          'lyricsList': {
            'structuredLyrics': [
              {
                'synced': false,
                'line': [
                  {'value': ' '},
                ],
              },
            ],
          },
        },
      ]) {
        expect(await source((_) => _ok(body)).fetchLyrics(song), isNull);
        expect(calls, hasLength(1));
      }
    });

    test('server cũ thì hỏi bằng tên bài và ca sĩ', () async {
      for (final unsupported in [
        _failed(70),
        _failed(0),
        http.Response('<html>404</html>', 404),
      ]) {
        final s = source(
          (uri) => uri.path.endsWith('getLyrics.view')
              ? _ok({
                  'lyrics': {'value': 'one\r\ntwo\n\nthree\n'},
                })
              : unsupported,
        );
        final lyrics = (await s.fetchLyrics(song))!;
        expect(lyrics.lines.map((l) => l.text), ['one', 'two', '', 'three']);
        expect(calls.last.queryParameters['title'], 'Lanterns');
        expect(calls.last.queryParameters['artist'], 'Mira');
      }
    });

    test(
      'mất mạng hay sai đăng nhập là lỗi, không phải không có lời',
      () async {
        await expectLater(
          source((_) => throw const SocketException('x')).fetchLyrics(song),
          throwsKind(SourceErrorKind.unreachable),
        );
        await expectLater(
          source((_) => _failed(40)).fetchLyrics(song),
          throwsKind(SourceErrorKind.credentials),
        );
        expect(calls, hasLength(1));
      },
    );
  });

  test('phát và tải dùng file gốc', () {
    final s = source((_) => _ok({}));
    expect(s.streamUri('1').queryParameters['format'], 'raw');
    expect(s.streamUri('1', transcode: true).queryParameters['format'], 'mp3');
  });

  test('đọc địa chỉ người dùng gõ', () {
    String parse(String text) => '${parseServerAddress(text)}';
    expect(parse('music.example.com'), 'https://music.example.com');
    expect(parse(' https://a.b/music/ '), 'https://a.b/music');
    expect(parse('https://a.b/music/rest/'), 'https://a.b/music');
    expect(parse('http://192.168.1.5:4533/app/'), 'http://192.168.1.5:4533');
    expect(parse('192.168.1.5:4533'), 'https://192.168.1.5:4533');
    for (final bad in [
      '',
      'ftp://a.b',
      'https://',
      'my server',
      'https://u:p@a.b',
    ]) {
      expect(
        () => parseServerAddress(bad),
        throwsKind(SourceErrorKind.invalidAddress),
        reason: bad,
      );
    }
  });
}
