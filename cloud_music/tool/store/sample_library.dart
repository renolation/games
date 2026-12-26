import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';

import '../../test/support/fakes.dart';

/// Thư viện tự đặt cho ảnh cửa hàng: không có tên hay bìa của nhạc thật.
const _albums = [
  (
    'Harbour Lights',
    'Mira Solen',
    2019,
    'harbour',
    [
      'Lanterns',
      'Last Boat Home',
      'Salt on the Rail',
      'Pilot Book',
      'Tidewater',
      'Low Bridge',
    ],
  ),
  (
    'Slow Engine',
    'Juno Park',
    2021,
    'slow',
    [
      'Idle Hours',
      'Second Gear',
      'Copper Wire',
      'Long Way Round',
      'Cooling Down',
    ],
  ),
  (
    'Night Ferry',
    'Odd Harbor',
    2017,
    'night',
    [
      'Upper Deck',
      'Engine Room Waltz',
      'Cold Tea',
      'Halfway Across',
      'Arrivals',
    ],
  ),
  (
    'Glass Garden',
    'Ada Voss',
    2022,
    'glass',
    [
      'Greenhouse',
      'Thin Light',
      'Petal by Petal',
      'Rain on the Roof',
      'Overgrown',
    ],
  ),
  (
    'Red Letter Days',
    'Common Field',
    2015,
    'red',
    ['Calendar', 'Post Office Blues', 'Paper Crown', 'Every Other Sunday'],
  ),
  (
    'Paper Planets',
    'The Low Tides',
    2020,
    'paper',
    ['Orbit', 'Cardboard Moon', 'Signal Lost', 'Gravity Well', 'Slow Comet'],
  ),
  (
    'High Country',
    'Wren Hollis',
    2018,
    'ridge',
    ['Tree Line', 'Switchbacks', 'Thin Air', 'Valley Lights'],
  ),
  (
    'Static Bloom',
    'Neon Orchard',
    2023,
    'signal',
    ['Carrier Wave', 'Pink Noise', 'Soft Reset', 'After Image'],
  ),
  ('Kitchen Radio', 'Juno Park', 2024, 'slow', ['Kettle Song', 'Crumbs']),
  ('Warm Front', 'Mira Solen', 2016, 'harbour', ['Barometer', 'South Wind']),
  (
    'Small Hours',
    'Odd Harbor',
    2014,
    'night',
    ['Quarter Past Two', 'Night Bus'],
  ),
  ('Window Seat', 'Ada Voss', 2020, 'glass', ['Aisle Nine', 'Clouds Below']),
  ('Handwritten', 'Common Field', 2012, 'red', ['Margins', 'Dear You']),
];

const songMegabytes = 9;

Future<void> fillSampleLibrary(
  DriftLibraryRepository library,
  FakeServer server,
) async {
  await library.writePage(
    'a',
    1,
    albums: [
      for (final (i, (title, artist, year, cover, _)) in _albums.indexed)
        album(
          '$i',
          title: title,
          artist: artist,
          year: year,
          cover: cover,
          added: DateTime(2025, 12, 30 - i),
        ),
    ],
    tracks: [
      for (final (i, (title, artist, _, cover, songs)) in _albums.indexed)
        for (final (n, song) in songs.indexed)
          track(
            '$i-$n',
            title: song,
            artist: artist,
            album: title,
            albumId: '$i',
            // Album đầu có hai đĩa để thấy app giữ đúng thứ tự.
            disc: i == 0 && n > 3 ? 2 : 1,
            no: i == 0 && n > 3 ? n - 3 : n + 1,
            seconds: 187 + (i * 37 + n * 53) % 160,
            cover: cover,
            suffix: 'flac',
            bitDepth: 24,
            sampleRate: 96000,
          ),
    ],
  );
  server.lyrics['0-1'] = Lyrics.synced([
    for (final (i, line) in const [
      'The harbour hums a quiet tune',
      'Ropes are slack beneath the moon',
      'I count the windows, one by one',
      'Until the last boat home is gone',
      'Hold the lantern, hold it high',
      'Paint a road across the sky',
      'We were never good at leaving',
      'But the tide keeps its own time',
    ].indexed)
      LyricLine(line, start: Duration(seconds: 60 + i * 6)),
  ]);
}
