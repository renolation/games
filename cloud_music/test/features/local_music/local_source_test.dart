import 'package:cloud_music/features/library/domain/entities/album.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/local_music/data/channel_local_music_device.dart';
import 'package:cloud_music/features/local_music/domain/local_music_device.dart';
import 'package:cloud_music/features/local_music/domain/local_source.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(Map<String, Album>, List<Track>)> read(FakeDevice device) async {
    final albums = <String, Album>{};
    final tracks = <Track>[];
    await for (final page in LocalSource(device).fetchLibrary()) {
      for (final album in page.albums) {
        albums[album.key.id] = album;
      }
      tracks.addAll(page.tracks);
    }
    return (albums, tracks);
  }

  test('đọc hết mọi trang, album trải trên hai trang vẫn là một', () async {
    final (albums, tracks) = await read(
      FakeDevice(
        files: [
          for (var i = 0; i < LocalSource.pageSize + 20; i++)
            localSong('$i', artist: i < LocalSource.pageSize ? 'Ada' : 'Juno'),
        ],
      ),
    );
    expect(tracks, hasLength(LocalSource.pageSize + 20));
    expect(albums.values.single.artist, LocalSource.variousArtists);
    // Mọi bài dùng chung ảnh của bài đầu.
    expect({for (final t in tracks) t.coverId}, {albums['7']!.coverId});
    expect(LocalSource.songIdOfCover(albums['7']!.coverId!), '0');
  });

  test('ca sĩ của album lấy từ tag, không có thì từ các bài', () async {
    final (albums, _) = await read(
      FakeDevice(
        files: [
          localSong('1', albumId: 'a', artist: 'Ada'),
          localSong('2', albumId: 'a', artist: 'Ada'),
          localSong('3', albumId: 'b', artist: 'Ada', albumArtist: 'Band'),
          localSong('4', albumId: 'b', artist: 'Juno', albumArtist: 'Band'),
        ],
      ),
    );
    expect((albums['a']!.artist, albums['b']!.artist), ('Ada', 'Band'));
  });

  test('file không có tag thì mỗi bài một ảnh', () async {
    final (_, tracks) = await read(
      FakeDevice(
        files: [
          for (final id in ['1', '2'])
            localSong(id, artist: null, album: 'Download', folder: 'Download'),
        ],
      ),
    );
    expect(tracks.first.artist, '');
    expect(tracks[0].coverId, isNot(tracks[1].coverId));
  });

  group('kênh gọi sang hệ điều hành', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final device = ChannelLocalMusicDevice(
      Uri.parse('content://media/external/audio/media/'),
    );
    void answer(Object? Function(MethodCall call) body) {
      messenger.setMockMethodCallHandler(
        ChannelLocalMusicDevice.channel,
        (call) async => body(call),
      );
    }

    tearDown(
      () => messenger.setMockMethodCallHandler(
        ChannelLocalMusicDevice.channel,
        null,
      ),
    );

    test('số đĩa gộp trong số bài được tách ra, đơn vị được đổi', () {
      final song = ChannelLocalMusicDevice.songOf({
        'id': '12',
        'title': ' Tidewater ',
        'artist': '<unknown>',
        'track': 2005,
        'durationMs': 61000,
        'bitRate': 320000,
        'suffix': 'MP3',
        'year': 0,
      });
      expect((song.discNo, song.trackNo), (2, 5));
      expect((song.title, song.artist), ('Tidewater', null));
      expect((song.bitRate, song.suffix, song.year), (320, 'mp3', null));
      expect(song.duration, const Duration(seconds: 61));
    });

    test('tag số đĩa dạng 1/2 được ưu tiên', () {
      final song = ChannelLocalMusicDevice.songOf({
        'id': '1',
        'disc': '1/2',
        'track': 7,
      });
      expect((song.discNo, song.trackNo), (1, 7));
    });

    test('địa chỉ phát, kể cả tên file có ký tự lạ', () {
      expect(
        '${device.uriOf('12')}',
        'content://media/external/audio/media/12',
      );
      final files = ChannelLocalMusicDevice(Uri.directory('/a b/Documents'));
      expect(
        files.uriOf('Mới/50% #1.mp3').toFilePath(),
        '/a b/Documents/Mới/50% #1.mp3',
      );
    });

    test('lỗi không bao giờ thành danh sách rỗng', () async {
      Future<Object?> errorOf(Object? Function(MethodCall) body) async {
        answer(body);
        try {
          await device.songs(after: null, limit: 1, minDuration: Duration.zero);
        } on SourceException catch (error) {
          return error.kind;
        }
        return null;
      }

      expect(
        await errorOf((_) => throw PlatformException(code: 'no_access')),
        SourceErrorKind.phoneAccess,
      );
      expect(
        await errorOf((_) => throw PlatformException(code: 'failed')),
        SourceErrorKind.phoneScan,
      );
      expect(await errorOf((_) => null), SourceErrorKind.phoneScan);
    });

    test('quyền', () async {
      answer((_) => 'blocked');
      expect(await device.access(), MusicAccess.blocked);
      answer((_) => throw PlatformException(code: 'failed'));
      expect(await device.requestAccess(), MusicAccess.denied);
    });
  });
}
