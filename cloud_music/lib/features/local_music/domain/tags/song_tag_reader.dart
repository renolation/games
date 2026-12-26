import 'dart:typed_data';

import '../../../lyrics/domain/entities/lyrics.dart';
import '../../../lyrics/domain/lrc.dart';
import 'file_reader.dart';
import 'id3_reader.dart';
import 'song_tags.dart';
import 'tag_text.dart';

/// Đọc thông tin trong file nhạc. Nhận dạng theo nội dung, không theo đuôi
/// file. DSF, DFF, MP3 và WAV đọc đủ thông tin ID3; FLAC và M4A chỉ đọc lời, vì
/// những thứ khác hệ điều hành đã đọc đúng.
///
/// Null khi file không có thông tin hoặc không nhận ra. File hỏng không ném lỗi.
Future<SongTags?> readSongTags(ReadBytes read) async {
  final file = FileReader(read);
  final start = await file.bytes(0, 12);
  if (start == null) return null;
  try {
    return switch (start.code(0)) {
      'DSD ' => await _dsf(file),
      'FRM8' => await _dff(file),
      'fLaC' => await _flac(file, 4),
      'RIFF' => await _wav(file),
      _ when start.code(4) == 'ftyp' => await _mp4(file),
      _ when start.code(0).startsWith('ID3') => await _id3AtStart(file),
      _ => null,
    };
  } on RangeError {
    // Độ dài ghi trong file sai.
    return null;
  }
}

/// Chặn file hỏng làm vòng lặp chạy mãi.
const _maxChunks = 1000;

/// Phần đầu DSF ghi chỗ bắt đầu của ID3, thường ở cuối file.
Future<SongTags?> _dsf(FileReader file) async {
  final header = await file.bytes(0, 28);
  final offset = header?.uint64(20, Endian.little) ?? 0;
  return offset <= 0 ? null : readId3(file, offset);
}

/// DFF không có chỗ chính thức cho album. Phần lớn phần mềm thêm khối "ID3 ";
/// không có thì còn tên bài và ca sĩ trong khối DIIN.
Future<SongTags?> _dff(FileReader file) async {
  String? title;
  String? artist;
  await for (final (name, offset, size) in _iffChunks(file, 16, null)) {
    if (name == 'ID3 ') {
      final tags = await readId3(file, offset);
      if (tags != null) return tags;
    }
    if (name != 'DIIN') continue;
    await for (final (inner, at, length) in _iffChunks(
      file,
      offset,
      offset + size,
    )) {
      if (inner != 'DITI' && inner != 'DIAR') continue;
      final count = (await file.bytes(at, 4))?.uint32(0) ?? 0;
      if (count == 0 || count + 4 > length) continue;
      final raw = await file.bytes(at + 4, count);
      if (raw == null) continue;
      final text = decodeUnmarkedText(raw).replaceAll('\u0000', '').trim();
      if (text.isEmpty) continue;
      inner == 'DITI' ? title = text : artist = text;
    }
  }
  return title == null && artist == null
      ? null
      : SongTags(title: title, artist: artist);
}

/// Khối của DFF: tên 4 byte, độ dài 8 byte, đệm cho chẵn.
Stream<(String, int, int)> _iffChunks(FileReader file, int from, int? end) =>
    _chunks(file, from, end, 12, (header) => header.uint64(4));

Future<SongTags?> _wav(FileReader file) async {
  await for (final (name, offset, _) in _chunks(
    file,
    12,
    null,
    8,
    (header) => header.uint32(4, Endian.little),
  )) {
    if (name.toLowerCase() == 'id3 ') return readId3(file, offset);
  }
  return null;
}

/// Tên, chỗ bắt đầu nội dung và độ dài của từng khối.
Stream<(String, int, int)> _chunks(
  FileReader file,
  int from,
  int? end,
  int headerSize,
  int Function(Uint8List header) sizeOf,
) async* {
  var at = from;
  for (var i = 0; i < _maxChunks; i++) {
    if (end != null && at + headerSize > end) return;
    final header = await file.bytes(at, headerSize);
    if (header == null) return;
    final size = sizeOf(header);
    if (size < 0) return;
    yield (header.code(0), at + headerSize, size);
    at += headerSize + size + (size & 1);
  }
}

/// Có file FLAC bị chèn ID3 ở trước.
Future<SongTags?> _id3AtStart(FileReader file) async {
  final header = (await file.bytes(0, 10))!;
  final size = header[6] << 21 | header[7] << 14 | header[8] << 7 | header[9];
  final after = await file.bytes(10 + size, 4);
  return after != null && after.code(0) == 'fLaC'
      ? _flac(file, 14 + size)
      : readId3(file, 0);
}

Future<SongTags?> _flac(FileReader file, int from) async {
  var at = from;
  for (var i = 0; i < _maxChunks; i++) {
    final header = await file.bytes(at, 4);
    if (header == null) return null;
    final size = header[1] << 16 | header[2] << 8 | header[3];
    if (header[0] & 0x7F == 4) {
      final block = await file.bytes(at + 4, size);
      return block == null ? null : SongTags(lyrics: _vorbisLyrics(block));
    }
    if (header[0] & 0x80 != 0) return null;
    at += 4 + size;
  }
  return null;
}

/// Tên phần mềm, số trường, rồi từng trường "TÊN=giá trị" bằng UTF-8.
List<Lyrics> _vorbisLyrics(Uint8List block) {
  final lyrics = <Lyrics>[];
  var at = 4 + block.uint32(0, Endian.little);
  final count = block.uint32(at, Endian.little);
  at += 4;
  for (var i = 0; i < count && at + 4 <= block.length; i++) {
    final size = block.uint32(at, Endian.little);
    final field = Uint8List.sublistView(block, at + 4, at + 4 + size);
    at += 4 + size;
    final equals = field.indexOf(0x3D);
    if (equals <= 0) continue;
    if (isLyricsField(String.fromCharCodes(field, 0, equals))) {
      lyrics.add(
        parseLrc(decodeUnmarkedText(Uint8List.sublistView(field, equals + 1))),
      );
    }
  }
  return lyrics;
}

/// Lời nằm ở moov / udta / meta / ilst / ©lyr / data.
Future<SongTags?> _mp4(FileReader file) async {
  (int, int)? box = (0, 1 << 48);
  for (final name in ['moov', 'udta', 'meta', 'ilst', '\u00A9lyr', 'data']) {
    box = await _findBox(file, box!.$1, box.$2, name);
    if (box == null) return null;
    // "meta" có thêm 4 byte phiên bản trước các hộp con.
    if (name == 'meta') box = (box.$1 + 4, box.$2);
  }
  // 4 byte kiểu dữ liệu, 4 byte ngôn ngữ.
  final (start, end) = box!;
  if (end - start <= 8 || end - start > 1024 * 1024) return null;
  final raw = await file.bytes(start + 8, end - start - 8);
  return raw == null
      ? null
      : SongTags(lyrics: [parseLrc(decodeUnmarkedText(raw))]);
}

/// Phần nội dung của hộp [name] nằm trong khoảng cho trước.
Future<(int, int)?> _findBox(
  FileReader file,
  int from,
  int end,
  String name,
) async {
  var at = from;
  for (var i = 0; i < _maxChunks && at + 8 <= end; i++) {
    final header = await file.bytes(at, 8);
    if (header == null) return null;
    var size = header.uint32(0);
    var headerSize = 8;
    if (size == 1) {
      size = (await file.bytes(at + 8, 8))?.uint64(0) ?? -1;
      headerSize = 16;
    } else if (size == 0) {
      size = end - at;
    }
    if (size < headerSize) return null;
    if (header.code(4) == name) return (at + headerSize, at + size);
    at += size;
  }
  return null;
}
