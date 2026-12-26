import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Server Subsonic giả để chạy thử app khi không có Navidrome.
///
///   dart run tool/mock_server.dart [cổng] [số album]
///
/// Đăng nhập: demo / demo. Máy ảo Android gọi vào máy tính qua 10.0.2.2.
/// Nhạc là tiếng bíp tự tạo, mỗi bài một cao độ để nghe ra khi sang bài.
Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 4533 : int.parse(args[0]);
  final albumCount = args.length < 2 ? 30 : int.parse(args[1]);
  final library = _Library(albumCount);
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('Mock server: http://localhost:$port (demo / demo)');
  await for (final request in server) {
    try {
      await _handle(request, library);
    } on Object catch (error) {
      // App bỏ ngang kết nối khi sang bài là chuyện thường.
      stderr.writeln('${request.uri.path}: $error');
    }
  }
}

const _tracksPerAlbum = 8;
const _seconds = 20;

class _Library {
  _Library(int albumCount)
    : albums = [
        for (var a = 0; a < albumCount; a++)
          {
            'id': 'al$a',
            'name': 'Demo Album ${a + 1}',
            'artist': 'Demo Artist ${a ~/ 3 + 1}',
            'year': 2000 + a % 25,
            'coverArt': 'al$a',
            'created': DateTime.utc(2026)
                .subtract(Duration(days: a))
                .toIso8601String(),
          },
      ];

  final List<Map<String, Object>> albums;
  final playlists = <String, ({String name, List<String> songs})>{
    'p1': (name: 'Demo playlist', songs: ['s0', 's9', 's18']),
  };

  final starred = {'s2'};

  int get songCount => albums.length * _tracksPerAlbum;

  Map<String, Object> song(int index) {
    final album = albums[index ~/ _tracksPerAlbum];
    final track = index % _tracksPerAlbum;
    return {
      'id': 's$index',
      'title': 'Tone ${track + 1}',
      'album': album['name']!,
      'albumId': album['id']!,
      'artist': album['artist']!,
      'coverArt': album['id']!,
      'discNumber': track < 4 ? 1 : 2,
      'track': track % 4 + 1,
      'duration': _seconds,
      'size': _wavSize,
      'suffix': 'wav',
      'contentType': 'audio/wav',
      'bitDepth': 16,
      'samplingRate': _sampleRate,
      'genre': index.isEven ? 'Tones' : 'Beeps',
      'created': album['created']!,
      'replayGain': {'trackGain': -6.5 + index % 5, 'trackPeak': 0.9},
      // Một nửa số bài chưa nghe lần nào.
      if (index % 16 < 8) ...{
        'playCount': 12 - index % 8,
        'played': DateTime.utc(2025, 1 + index % 12, 3).toIso8601String(),
      },
      if (starred.contains('s$index')) 'starred': '2026-01-01T00:00:00Z',
    };
  }

  Map<String, Object> playlist(String id, {required bool withSongs}) {
    final (:name, :songs) = playlists[id]!;
    return {
      'id': id,
      'name': name,
      'owner': 'demo',
      'songCount': songs.length,
      'duration': songs.length * _seconds,
      if (withSongs)
        'entry': [for (final s in songs) song(int.parse(s.substring(1)))],
    };
  }
}

Future<void> _handle(HttpRequest request, _Library library) async {
  final query = request.uri.queryParametersAll;
  String? one(String key) => query[key]?.firstOrNull;
  int number(String key, int fallback) =>
      int.tryParse(one(key) ?? '') ?? fallback;
  final command = request.uri.pathSegments.lastOrNull?.replaceAll('.view', '');

  final token = md5.convert(utf8.encode('demo${one('s')}')).toString();
  if (one('u') != 'demo' || one('t') != token) {
    return _reply(request, {
      'status': 'failed',
      'error': {'code': 40, 'message': 'Wrong username or password'},
    });
  }

  List<T> page<T>(int total, String prefix, T Function(int index) item) {
    final from = number('${prefix}Offset', 0);
    final to = min(total, from + number('${prefix}Count', 20));
    return [for (var i = from; i < to; i++) item(i)];
  }

  final id = one('id') ?? '';
  switch (command) {
    case 'stream':
      return _bytes(request, _wav(int.parse(id.substring(1))), 'audio/wav');
    case 'getCoverArt':
      return _bytes(request, _cover(int.parse(id.substring(2))), 'image/bmp');
    case 'ping' || 'scrobble':
      return _reply(request, {});
    case 'star':
      library.starred.add(id);
      return _reply(request, {});
    case 'unstar':
      library.starred.remove(id);
      return _reply(request, {});
    case 'getStarred2':
      return _reply(request, {
        'starred2': {
          'song': [
            for (final id in library.starred)
              library.song(int.parse(id.substring(1))),
          ],
        },
      });
    case 'getOpenSubsonicExtensions':
      return _reply(request, {
        'openSubsonicExtensions': [
          {
            'name': 'songLyrics',
            'versions': [1],
          },
        ],
      });
    case 'getLyricsBySongId':
      return _reply(request, {
        'lyricsList': _lyrics(int.parse(id.substring(1))),
      });
    case 'search3':
      return _reply(request, {
        'searchResult3': {
          'album': page(
            library.albums.length,
            'album',
            (i) => library.albums[i],
          ),
          'song': page(library.songCount, 'song', library.song),
        },
      });
    case 'getPlaylists':
      return _reply(request, {
        'playlists': {
          'playlist': [
            for (final id in library.playlists.keys)
              library.playlist(id, withSongs: false),
          ],
        },
      });
    case 'createPlaylist':
      final id = 'p${library.playlists.length + 1}';
      library.playlists[id] = (
        name: one('name') ?? id,
        songs: [...?query['songId']],
      );
      return _reply(request, {
        'playlist': library.playlist(id, withSongs: true),
      });
    case 'getPlaylist' when library.playlists.containsKey(id):
      return _reply(request, {
        'playlist': library.playlist(id, withSongs: true),
      });
    case 'updatePlaylist' when library.playlists.containsKey(one('playlistId')):
      final id = one('playlistId')!;
      final (:name, :songs) = library.playlists[id]!;
      final removed = {...?query['songIndexToRemove']?.map(int.parse)};
      library.playlists[id] = (
        name: one('name') ?? name,
        songs: [
          for (final (i, s) in songs.indexed)
            if (!removed.contains(i)) s,
          ...?query['songIdToAdd'],
        ],
      );
      return _reply(request, {});
    case 'deletePlaylist':
      library.playlists.remove(id);
      return _reply(request, {});
    default:
      return _reply(request, {
        'status': 'failed',
        'error': {'code': 70, 'message': 'Not found'},
      });
  }
}

/// Lần lượt: lời có thời gian, lời thường, không có lời.
Map<String, Object> _lyrics(int index) => switch (index % 3) {
  0 => {
    'structuredLyrics': [
      {
        'lang': 'eng',
        'synced': true,
        'offset': 0,
        'line': [
          for (final (i, text) in _words.indexed)
            {'start': 1000 + i * 2500, 'value': text},
        ],
      },
    ],
  },
  1 => {
    'structuredLyrics': [
      {
        'lang': 'xxx',
        'synced': false,
        'line': [
          for (final text in _words) {'value': text},
        ],
      },
    ],
  },
  _ => {},
};

const _words = [
  'One small tone to start the day',
  'Two more beeps along the way',
  'Nothing here but sine and time',
  '',
  'Every second keeps the line',
  'Hold the note and let it go',
  'This is all the words I know',
];

Future<void> _reply(HttpRequest request, Map<String, Object> body) {
  request.response
    ..headers.contentType = ContentType.json
    ..write(
      jsonEncode({
        'subsonic-response': {
          'status': 'ok',
          'version': '1.16.1',
          'type': 'mock',
          'openSubsonic': true,
          ...body,
        },
      }),
    );
  return request.response.close();
}

/// Trả file, có hỗ trợ tua (HTTP Range) như server thật.
Future<void> _bytes(HttpRequest request, Uint8List data, String type) {
  final response = request.response;
  final range = RegExp(r'^bytes=(\d+)-(\d*)$')
      .firstMatch(request.headers.value(HttpHeaders.rangeHeader) ?? '');
  var from = 0;
  var to = data.length;
  if (range != null) {
    from = min(int.parse(range[1]!), data.length);
    if (range[2]!.isNotEmpty) to = min(int.parse(range[2]!) + 1, data.length);
    response
      ..statusCode = HttpStatus.partialContent
      ..headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $from-${to - 1}/${data.length}',
      );
  }
  response
    ..headers.set(HttpHeaders.contentTypeHeader, type)
    ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes')
    ..contentLength = to - from
    ..add(Uint8List.sublistView(data, from, to));
  return response.close();
}

const _sampleRate = 22050;
const _wavSize = 44 + _seconds * _sampleRate * 2;

Uint8List _wav(int index) {
  final data = ByteData(_wavSize);
  void text(int at, String value) =>
      data.buffer.asUint8List().setAll(at, ascii.encode(value));
  text(0, 'RIFF');
  data.setUint32(4, _wavSize - 8, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, _sampleRate, Endian.little)
    ..setUint32(28, _sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, _wavSize - 44, Endian.little);
  final pitch = 220 * pow(2, index % 24 / 12);
  for (var i = 0; i < _seconds * _sampleRate; i++) {
    final t = i / _sampleRate;
    // Ngân rồi tắt mỗi giây cho đỡ chói tai.
    final volume = 6000 * (1 - t % 1);
    data.setInt16(
      44 + i * 2,
      (sin(2 * pi * pitch * t) * volume).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

/// Ảnh BMP hai màu, đủ để thử màu gáy đĩa.
Uint8List _cover(int index) {
  const side = 64;
  const size = 54 + side * side * 4;
  final data = ByteData(size)
    ..setUint8(0, 0x42)
    ..setUint8(1, 0x4D)
    ..setUint32(2, size, Endian.little)
    ..setUint32(10, 54, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setInt32(18, side, Endian.little)
    ..setInt32(22, side, Endian.little)
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 32, Endian.little);
  final random = Random(index);
  final colors = [
    for (var i = 0; i < 2; i++) 0xFF000000 | random.nextInt(0x1000000),
  ];
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final inside = pow(x - side / 2, 2) + pow(y - side / 2, 2) < 400;
      data.setUint32(
        54 + (y * side + x) * 4,
        colors[inside ? 1 : 0],
        Endian.little,
      );
    }
  }
  return data.buffer.asUint8List();
}
