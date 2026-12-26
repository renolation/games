import 'package:cloud_music/features/library/domain/entities/music_folder.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  Track at(String path, {String artist = 'Mira Solen', String? title}) =>
      track(path, path: path, artist: artist, title: title);

  final volumes = MusicFolder.volumesOf([
    at('9C33-6BBD/FLAC/Mira/10 End.flac'),
    at('9C33-6BBD/FLAC/Mira/2 Start.flac'),
    at('9C33-6BBD/FLAC/Mira/Live/1 Ổn.flac'),
    at('9C33-6BBD/FLAC/loose.flac', artist: ''),
    at('phone/Music/b/x.mp3'),
    at('phone/root.mp3'),
    track('from a server'),
  ]);

  test('điện thoại đứng trước, bài của server không tính', () {
    expect(volumes.map((v) => (v.path, v.isPhone, v.allSongs.length)), [
      ('phone', true, 2),
      ('9C33-6BBD', false, 4),
    ]);
  });

  test('thư mục con trước, rồi tới bài theo tên file, số theo giá trị', () {
    final flac = volumes.last.folders.single;
    expect(flac.name, 'FLAC');
    expect(flac.folderCount, 2);
    expect(flac.allSongs.map(fileNameOf), [
      '1 Ổn.flac',
      '2 Start.flac',
      '10 End.flac',
      'loose.flac',
    ]);
    expect(volumes.first.songs.map(fileNameOf), ['root.mp3']);
  });

  test('tìm đúng thư mục và các tầng phía trên', () {
    final live = MusicFolder.find(volumes, '9C33-6BBD/FLAC/Mira/Live')!;
    expect(live.parents.map((f) => f.path), [
      '9C33-6BBD',
      '9C33-6BBD/FLAC',
      '9C33-6BBD/FLAC/Mira',
    ]);
    expect(MusicFolder.find(volumes, '9C33-6BBD/FLA'), isNull);
    expect(MusicFolder.find(volumes, 'phone/Music/b/c'), isNull);
  });

  test('tìm trong thư mục theo tên file và ca sĩ, không cần dấu', () {
    final flac = volumes.last.folders.single;
    expect(flac.search('on.flac mira').map(fileNameOf), ['1 Ổn.flac']);
    expect(flac.search('x.mp3'), isEmpty);
  });

  test('file không có ca sĩ thì giữ đuôi', () {
    expect(fileLabelOf(at('phone/01 Slow.flac')), '01 Slow');
    expect(fileLabelOf(at('phone/track_04.flac', artist: '')), 'track_04.flac');
  });
}
