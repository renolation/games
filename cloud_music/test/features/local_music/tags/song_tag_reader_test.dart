import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_music/features/local_music/domain/dsd_tags.dart';
import 'package:cloud_music/features/local_music/domain/local_lyrics.dart';
import 'package:cloud_music/features/local_music/domain/tags/song_tag_reader.dart';
import 'package:cloud_music/features/local_music/domain/tags/song_tags.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

List<int> _be(int value, [int bytes = 4]) => [
  for (var i = bytes - 1; i >= 0; i--) value >> (8 * i) & 0xFF,
];
List<int> _le(int value, [int bytes = 4]) =>
    _be(value, bytes).reversed.toList();
List<int> _safe(int value) => [
  for (var i = 3; i >= 0; i--) value >> (7 * i) & 0x7F,
];
List<int> _utf16(String text) => [
  0xFF,
  0xFE,
  for (final unit in text.codeUnits) ..._le(unit, 2),
];

List<int> _frame(
  String name,
  List<int> body, {
  int version = 3,
  int flags = 0,
}) => version == 2
    ? [...ascii.encode(name), ..._be(body.length, 3), ...body]
    : [
        ...ascii.encode(name),
        ...version == 4 ? _safe(body.length) : _be(body.length),
        0,
        flags,
        ...body,
      ];
List<int> _tag(List<List<int>> frames, {int version = 3, int flags = 0}) {
  final body = [for (final frame in frames) ...frame];
  return [
    ...ascii.encode('ID3'),
    version,
    0,
    flags,
    ..._safe(body.length),
    ...body,
  ];
}

List<int> _dsf(List<int> tag, {int? offset}) => [
  ...ascii.encode('DSD '),
  ..._le(28, 8),
  ..._le(28 + 5000 + tag.length, 8),
  ..._le(offset ?? 5028, 8),
  ...List.filled(5000, 0x69),
  ...tag,
];
List<int> _chunk(String name, List<int> body) => [
  ...ascii.encode(name),
  ..._be(body.length, 8),
  ...body,
  if (body.length.isOdd) 0,
];
List<int> _box(String name, List<int> body) => [
  ..._be(body.length + 8),
  ...latin1.encode(name),
  ...body,
];

Future<SongTags?> _read(List<int> file, {void Function(int length)? onRead}) {
  final bytes = Uint8List.fromList(file);
  return readSongTags((offset, length) async {
    final part = Uint8List.sublistView(
      bytes,
      offset.clamp(0, bytes.length),
      (offset + length).clamp(0, bytes.length),
    );
    onRead?.call(part.length);
    return part;
  });
}

void main() {
  test('DSF: ID3 ở cuối file, chữ có dấu ở mọi bảng mã', () async {
    final tags = (await _read(
      _dsf(
        _tag([
          _frame('TIT2', [1, ..._utf16('Tiếng Việt')]),
          _frame('TPE1', [3, ...utf8.encode('Mira Solén')]),
          _frame('TPE2', [0, ...latin1.encode('Café')]),
          _frame('TALB', [0, ...utf8.encode('Đêm'), 0]),
          _frame('TRCK', [0, ...ascii.encode('04/17')]),
          _frame('TPOS', [0, ...ascii.encode('2/2')]),
          _frame('TYER', [0, ...ascii.encode('1998')]),
          _frame('TCON', [0, ...ascii.encode('(13)Pop')]),
        ]),
      ),
    ))!;
    expect(
      (tags.title, tags.artist, tags.albumArtist, tags.album),
      ('Tiếng Việt', 'Mira Solén', 'Café', 'Đêm'),
    );
    expect(
      (tags.trackNo, tags.discNo, tags.year, tags.genre),
      (4, 2, 1998, 'Pop'),
    );
  });

  test('DSF không có ID3 hoặc chỉ sai chỗ thì null', () async {
    expect(await _read(_dsf(const [], offset: 0)), isNull);
    expect(await _read(_dsf(const [], offset: 999999)), isNull);
    expect(await _read(_dsf(const [])), isNull);
  });

  test('DFF: ID3 thắng, không có thì lấy tên trong DIIN', () async {
    List<int> dff(List<List<int>> chunks) {
      final body = [...ascii.encode('DSD '), for (final c in chunks) ...c];
      return [...ascii.encode('FRM8'), ..._be(body.length, 8), ...body];
    }

    final info = _chunk('DIIN', [
      ..._chunk('DIAR', [..._be(3), ...ascii.encode('Ada')]),
      ..._chunk('DITI', [..._be(4), ...ascii.encode('Dawn')]),
    ]);
    final sound = _chunk('DSD ', List.filled(301, 0x69));
    final plain = (await _read(dff([sound, info])))!;
    expect((plain.title, plain.artist, plain.album), ('Dawn', 'Ada', null));
    final id3 = _chunk(
      'ID3 ',
      _tag([
        _frame('TIT2', [0, ...ascii.encode('Real')]),
      ]),
    );
    expect((await _read(dff([info, sound, id3])))!.title, 'Real');
  });

  test('ID3 2.2, và 2.4 ghi nhiều ca sĩ hoặc ghi sai kiểu độ dài', () async {
    final old = (await _read(
      _tag([
        _frame('TT2', [0, ...ascii.encode('Old')], version: 2),
      ], version: 2),
    ))!;
    expect(old.title, 'Old');

    final two = (await _read(
      _tag([
        _frame('TPE1', [3, ...utf8.encode('Ada\u0000Juno')], version: 4),
        _frame('TDRC', [3, ...ascii.encode('2011-05-01')], version: 4),
      ], version: 4),
    ))!;
    expect((two.artist, two.year), ('Ada, Juno', 2011));

    // Độ dài 200 ghi kiểu 2.3 trong tag 2.4.
    final long = 'x' * 199;
    final wrong = (await _read(
      _tag([
        _frame('TALB', [0, ...ascii.encode(long)]),
        _frame('TIT2', [0, ...ascii.encode('After')]),
      ], version: 4),
    ))!;
    expect((wrong.album, wrong.title), (long, 'After'));
  });

  test('gỡ byte đệm của cả tag', () async {
    // Chuỗi UTF-16 mở đầu bằng FF FE nên byte đệm nằm ngay trong chữ.
    final body = _frame('TIT2', [1, 0xFF, 0xFE, 0x41, 0xFF]);
    final padded = [
      for (final byte in body) ...[byte, if (byte == 0xFF) 0],
    ];
    final tag = [
      ...ascii.encode('ID3'),
      3,
      0,
      0x80,
      ..._safe(padded.length),
      ...padded,
    ];
    expect((await _read(tag))!.title, '\uFF41');
  });

  test('bỏ qua ảnh bìa lớn, không đọc nó', () async {
    var total = 0;
    final tags = await _read(
      _tag([
        _frame('APIC', List.filled(3000000, 1)),
        _frame('TIT2', [0, ...ascii.encode('Far')]),
      ]),
      onRead: (length) => total += length,
    );
    expect(tags!.title, 'Far');
    expect(total, lessThan(200000));
  });

  test('lời trong ID3: USLT, SYLT, TXXX', () async {
    const lrc = '[00:01.00]a\n[00:02.00]b';
    final tags = (await _read(
      _tag([
        _frame('USLT', [
          1,
          ...ascii.encode('eng'),
          ..._utf16(''),
          0,
          0,
          ..._utf16('Một\nHai'),
        ]),
        _frame('SYLT', [
          0,
          ...ascii.encode('eng'),
          2,
          1,
          0,
          ...ascii.encode('Hel'),
          0,
          ..._be(1000),
          ...ascii.encode('lo'),
          0,
          ..._be(1500),
          ...ascii.encode('\nBye'),
          0,
          ..._be(3000),
        ]),
        _frame('TXXX', [0, ...ascii.encode('LYRICS'), 0, ...ascii.encode(lrc)]),
      ]),
    ))!;
    final [plain, syllables, field] = tags.lyrics;
    expect(plain.isSynced, isFalse);
    expect(plain.lines.map((l) => l.text), ['Một', 'Hai']);
    expect(syllables.lines.map((l) => (l.start.inMilliseconds, l.text)), [
      (1000, 'Hello'),
      (3000, 'Bye'),
    ]);
    expect(field.isSynced, isTrue);
  });

  test('lời trong FLAC, kể cả sau ảnh lớn và khi có ID3 chèn trước', () async {
    List<int> field(String text) {
      final bytes = utf8.encode(text);
      return [..._le(bytes.length), ...bytes];
    }

    final comments = [
      ...field('ref'),
      ..._le(2),
      ...field('TITLE=x'),
      ...field('unsyncedlyrics=[00:01.00]Một\n[00:02.00]Hai'),
    ];
    final flac = [
      ...ascii.encode('fLaC'),
      0,
      ..._be(34, 3),
      ...List.filled(34, 0),
      6,
      ..._be(200000, 3),
      ...List.filled(200000, 7),
      0x84,
      ..._be(comments.length, 3),
      ...comments,
    ];
    for (final file in [
      flac,
      [..._tag([]), ...flac],
    ]) {
      expect((await _read(file))!.lyrics.single.lines.last.text, 'Hai');
    }
  });

  test('lời trong M4A, moov nằm cuối', () async {
    final data = _box('data', [
      ..._be(1),
      ..._be(0),
      ...utf8.encode('Một\nHai'),
    ]);
    final list = _box('ilst', [
      ..._box('\u00A9nam', data),
      ..._box('\u00A9lyr', data),
    ]);
    final file = [
      ..._box('ftyp', ascii.encode('M4A ')),
      ..._box('mdat', List.filled(100000, 0)),
      ..._box('moov', _box('udta', _box('meta', [0, 0, 0, 0, ...list]))),
    ];
    expect((await _read(file))!.lyrics.single.lines, hasLength(2));
  });

  test('WAV có khối id3', () async {
    final tag = _tag([
      _frame('TIT2', [0, ...ascii.encode('W')]),
    ]);
    final file = [
      ...ascii.encode('RIFF'),
      ..._le(0),
      ...ascii.encode('WAVE'),
      ...ascii.encode('data'),
      ..._le(101),
      ...List.filled(102, 0),
      ...ascii.encode('id3 '),
      ..._le(tag.length),
      ...tag,
    ];
    expect((await _read(file))!.title, 'W');
  });

  test('file cụt hoặc hỏng không làm app lỗi', () async {
    final random = Random(1);
    final good = [
      _dsf(
        _tag([
          _frame('USLT', [0, 1, 2, 3, 0, 65]),
          _frame('TIT2', [0, 65]),
        ]),
      ),
      _tag([
        _frame('TIT2', [1, ..._utf16('ab')], version: 4),
      ], version: 4),
      _box('ftyp', _box('moov', _box('udta', const []))),
      [
        ...ascii.encode('fLaC'),
        0x84,
        ..._be(12, 3),
        ..._le(0),
        ..._le(9),
        1,
        2,
        3,
        4,
      ],
      [
        ...ascii.encode('FRM8'),
        ..._be(9, 8),
        ...ascii.encode('DSD '),
        ..._chunk('DIIN', [1, 2, 3]),
      ],
    ];
    for (final file in good) {
      for (var i = 0; i < 300; i++) {
        final broken = [...file];
        final from = file.length > 5000 && random.nextBool() ? 5028 : 0;
        for (var n = 0; n < 3; n++) {
          final at = from + random.nextInt(min(60, file.length - from));
          broken[at] = random.nextInt(256);
        }
        await _read(broken.sublist(0, random.nextInt(broken.length) + 1));
        await _read(broken);
      }
    }
  });

  test(
    'lời trong file đứng trước file .lrc, trừ khi chỉ .lrc có giờ',
    () async {
      final device = FakeDevice()
        ..contents = {
          '1': Uint8List.fromList(
            _tag([
              _frame('USLT', [0, 1, 2, 3, 0, ...ascii.encode('inside')]),
            ]),
          ),
        };
      final lyrics = LocalLyrics(device);
      Future<String?> first(LocalLyrics from) async =>
          (await from.of('1'))?.lines.first.text;
      device.sidecars['1'] = utf8.encode('beside');
      expect(await first(lyrics), 'inside');
      expect(await first(LocalLyrics(device, embedded: false)), 'beside');
      device.sidecars['1'] = utf8.encode('[00:01.00]timed\n[00:02.00]b');
      expect(await first(lyrics), 'timed');
      expect(await first(LocalLyrics(device, sidecar: false)), 'inside');
      expect(
        await first(LocalLyrics(device, embedded: false, sidecar: false)),
        isNull,
      );
      expect(await lyrics.of('2'), isNull);
    },
  );

  test(
    'bài DSD chỉ đọc từ file khi hệ thống không biết ca sĩ, album',
    () async {
      final file = Uint8List.fromList(
        _dsf(
          _tag([
            _frame('TIT2', [0, ...ascii.encode('Real title')]),
            _frame('TPE1', [0, ...ascii.encode('Real artist')]),
            _frame('TALB', [0, ...ascii.encode('Real album')]),
          ]),
        ),
      );
      final device = FakeDevice()..contents = {'1': file, '2': file, '3': file};
      final untagged = await withDsdTags(
        localSong('1', artist: null, album: 'Music', suffix: 'dsf'),
        device,
      );
      expect(
        (untagged.title, untagged.artist, untagged.album, untagged.albumId),
        (
          'Real title',
          'Real artist',
          'Real album',
          'tag:Real artist/Real album',
        ),
      );
      final known = localSong('2', artist: "#1's", suffix: 'dsf');
      expect(await withDsdTags(known, device), same(known));
      final mp3 = localSong('3', artist: null, album: 'Music');
      expect(await withDsdTags(mp3, device), same(mp3));
      final broken = localSong(
        '4',
        artist: null,
        album: 'Music',
        suffix: 'dsf',
      );
      expect(await withDsdTags(broken, device), same(broken));
    },
  );
}
