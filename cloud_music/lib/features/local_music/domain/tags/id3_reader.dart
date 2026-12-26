import 'dart:typed_data';

import '../../../lyrics/domain/entities/lyrics.dart';
import '../../../lyrics/domain/lrc.dart';
import 'file_reader.dart';
import 'song_tags.dart';
import 'tag_text.dart';

/// Đọc ID3v2.2, 2.3 và 2.4 bắt đầu ở [offset]. Null khi ở đó không có ID3.
///
/// Đọc từng khung và bỏ qua khung không dùng, vì ảnh bìa trong tag có thể nặng
/// vài MB.
Future<SongTags?> readId3(FileReader file, int offset) async {
  final header = await file.bytes(offset, 10);
  if (header == null || String.fromCharCodes(header, 0, 3) != 'ID3') {
    return null;
  }
  final version = header[3];
  if (version < 2 || version > 4) return null;
  final flags = header[5];
  final size = _syncSafe(header, 6);
  if (size == null) return null;

  // Bản 2.2 và 2.3 chèn byte đệm trên cả tag, phải gỡ hết rồi mới tìm được
  // ranh giới các khung.
  if (flags & 0x80 != 0 && version < 4) {
    if (size > _maxWholeTag) return null;
    final body = await file.bytes(offset + 10, size);
    if (body == null) return null;
    final clean = _withoutPadding(body);
    return _readFrames(
      FileReader((from, length) async => _slice(clean, from, length)),
      from: 0,
      end: clean.length,
      version: version,
      flags: flags,
    );
  }
  return _readFrames(
    file,
    from: offset + 10,
    end: offset + 10 + size,
    version: version,
    flags: flags,
  );
}

const _maxWholeTag = 16 * 1024 * 1024;

/// Lời dài nhất cũng chỉ vài chục KB. Lớn hơn là khung hỏng.
const _maxFrame = 1024 * 1024;

const _oldNames = {
  'TT2': 'TIT2',
  'TP1': 'TPE1',
  'TP2': 'TPE2',
  'TAL': 'TALB',
  'TRK': 'TRCK',
  'TPA': 'TPOS',
  'TYE': 'TYER',
  'TCO': 'TCON',
  'ULT': 'USLT',
  'SLT': 'SYLT',
  'TXX': 'TXXX',
};
final _wanted = {..._oldNames.values, 'TDRC'};
final _frameName = RegExp(r'^[A-Z0-9]{3,4}$');

Future<SongTags> _readFrames(
  FileReader file, {
  required int from,
  required int end,
  required int version,
  required int flags,
}) async {
  final headerSize = version == 2 ? 6 : 10;
  final nameSize = version == 2 ? 3 : 4;
  final text = <String, String>{};
  final lyrics = <Lyrics>[];

  var at = from;
  if (version > 2 && flags & 0x40 != 0) {
    final extended = await file.bytes(at, 4);
    if (extended == null) return const SongTags();
    // Bản 2.4 tính cả 4 byte độ dài này, bản 2.3 thì không.
    at += version == 4 ? _syncSafe(extended, 0) ?? 0 : extended.uint32(0) + 4;
  }

  while (at + headerSize <= end) {
    final header = await file.bytes(at, headerSize);
    if (header == null) break;
    var name = String.fromCharCodes(header, 0, nameSize);
    if (!_frameName.hasMatch(name)) break;
    name = _oldNames[name] ?? name;
    final size = switch (version) {
      2 => header[3] << 16 | header[4] << 8 | header[5],
      3 => header.uint32(4),
      _ => await _sizeInVersion4(file, header, at, end),
    };
    final body = at + headerSize;
    at = body + size;
    if (size == 0) continue;
    if (at > end) break;
    if (!_wanted.contains(name) || size > _maxFrame) continue;
    final raw = await file.bytes(body, size);
    if (raw == null) break;
    final content = _frameContent(raw, version, version == 2 ? 0 : header[9]);
    if (content == null || content.isEmpty) continue;
    switch (name) {
      case 'USLT':
        if (_unsyncedLyrics(content) case final value?) lyrics.add(value);
      case 'SYLT':
        if (_syncedLyrics(content) case final value?) lyrics.add(value);
      case 'TXXX':
        final parts = _strings(content[0], content, 1);
        if (parts.length > 1 && isLyricsField(parts.first)) {
          lyrics.add(parseLrc(parts[1]));
        }
      default:
        // Bản 2.4 cho ghi nhiều giá trị, ví dụ hai ca sĩ.
        final value = _strings(content[0], content, 1)
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .join(', ');
        if (value.isNotEmpty) text.putIfAbsent(name, () => value);
    }
  }

  return SongTags(
    title: text['TIT2'],
    artist: text['TPE1'],
    album: text['TALB'],
    albumArtist: text['TPE2'],
    trackNo: leadingNumber(text['TRCK']),
    discNo: leadingNumber(text['TPOS']),
    year: leadingNumber(text['TDRC'] ?? text['TYER']),
    genre: _genre(text['TCON']),
    lyrics: lyrics,
  );
}

/// "2/12", "2011-05-01" lấy số đầu. 0 coi như không có.
int? leadingNumber(String? value) {
  final digits = RegExp(r'^\s*(\d{1,4})').firstMatch(value ?? '')?.group(1);
  final number = int.tryParse(digits ?? '');
  return number == 0 ? null : number;
}

/// Tên trường chứa lời ở những định dạng cho đặt tên tự do. ffmpeg ghi lời vào
/// MP3 thành trường tự đặt tên "USLT" chứ không phải khung USLT.
bool isLyricsField(String name) => const {
  'USLT',
  'LYRICS',
  'UNSYNCEDLYRICS',
  'UNSYNCED LYRICS',
  'SYNCEDLYRICS',
}.contains(name.toUpperCase());

/// Bản cũ ghi thể loại bằng số, có khi kèm chữ: "(17)Rock". Chỉ có số thì bỏ,
/// để dùng tên mà hệ điều hành đã tra.
String? _genre(String? value) {
  final name = value?.replaceFirst(RegExp(r'^(\(\d+\))+'), '').trim() ?? '';
  return name.isEmpty || int.tryParse(name) != null ? null : name;
}

/// Bốn byte, mỗi byte dùng 7 bit. Null khi có byte dùng cả 8 bit.
int? _syncSafe(Uint8List bytes, int at) {
  var value = 0;
  for (var i = at; i < at + 4; i++) {
    if (bytes[i] > 0x7F) return null;
    value = value << 7 | bytes[i];
  }
  return value;
}

/// Bản 2.4 quy định 7 bit mỗi byte, nhưng có phần mềm vẫn ghi kiểu 2.3. Kiểu
/// nào dẫn tới một khung khác hoặc hết tag thì kiểu đó đúng.
Future<int> _sizeInVersion4(
  FileReader file,
  Uint8List header,
  int at,
  int end,
) async {
  final plain = header.uint32(4);
  final safe = _syncSafe(header, 4);
  if (safe == null || safe == plain) return plain;
  Future<bool> leadsSomewhere(int size) async {
    final next = at + 10 + size;
    if (next == end) return true;
    if (next + 4 > end) return false;
    final name = await file.bytes(next, 4);
    return name != null &&
        (name.every((byte) => byte == 0) || _frameName.hasMatch(name.code(0)));
  }

  return !await leadsSomewhere(safe) && await leadsSomewhere(plain)
      ? plain
      : safe;
}

/// Null khi khung bị nén hoặc mã hóa.
Uint8List? _frameContent(Uint8List raw, int version, int flags) {
  if (version == 3) {
    if (flags & 0xC0 != 0) return null;
    return flags & 0x20 != 0 && raw.isNotEmpty
        ? Uint8List.sublistView(raw, 1)
        : raw;
  }
  if (version == 4) {
    if (flags & 0x0C != 0) return null;
    final skipped = (flags & 0x40 != 0 ? 1 : 0) + (flags & 0x01 != 0 ? 4 : 0);
    if (raw.length < skipped) return null;
    final content = Uint8List.sublistView(raw, skipped);
    return flags & 0x02 != 0 ? _withoutPadding(content) : content;
  }
  return raw;
}

/// ID3 chèn 0x00 sau mỗi 0xFF để máy nghe nhạc cũ không nhầm là tiếng.
Uint8List _withoutPadding(Uint8List bytes) {
  final clean = BytesBuilder(copy: false);
  var start = 0;
  for (var i = 0; i + 1 < bytes.length; i++) {
    if (bytes[i] == 0xFF && bytes[i + 1] == 0) {
      clean.add(Uint8List.sublistView(bytes, start, i + 1));
      start = i + 2;
      i++;
    }
  }
  clean.add(Uint8List.sublistView(bytes, start));
  return clean.takeBytes();
}

Uint8List _slice(Uint8List bytes, int from, int length) =>
    Uint8List.sublistView(
      bytes,
      from.clamp(0, bytes.length),
      (from + length).clamp(0, bytes.length),
    );

bool _isWide(int encoding) => encoding == 1 || encoding == 2;

/// Vị trí ký tự kết thúc chuỗi, hoặc cuối [bytes].
int _endOfString(int encoding, Uint8List bytes, int from) {
  if (!_isWide(encoding)) {
    final end = bytes.indexOf(0, from);
    return end < 0 ? bytes.length : end;
  }
  for (var i = from; i + 1 < bytes.length; i += 2) {
    if (bytes[i] == 0 && bytes[i + 1] == 0) return i;
  }
  return bytes.length;
}

String _string(int encoding, Uint8List bytes, int from, int end) {
  final part = Uint8List.sublistView(bytes, from, end);
  return switch (encoding) {
    // Có dấu thứ tự byte ở đầu; thiếu thì thường là máy Windows ghi.
    1 => decodeUtf16(part, Endian.little),
    2 => decodeUtf16(part, Endian.big),
    _ => decodeUnmarkedText(part),
  };
}

List<String> _strings(int encoding, Uint8List bytes, int from) {
  final parts = <String>[];
  for (var at = from; at < bytes.length;) {
    final end = _endOfString(encoding, bytes, at);
    parts.add(_string(encoding, bytes, at, end));
    at = end + (_isWide(encoding) ? 2 : 1);
  }
  return parts;
}

/// Mã chữ, 3 byte ngôn ngữ, mô tả, rồi lời.
Lyrics? _unsyncedLyrics(Uint8List content) {
  if (content.length < 5) return null;
  final encoding = content[0];
  final start =
      _endOfString(encoding, content, 4) + (_isWide(encoding) ? 2 : 1);
  if (start >= content.length) return null;
  final end = _endOfString(encoding, content, start);
  return parseLrc(_string(encoding, content, start, end));
}

/// Mã chữ, 3 byte ngôn ngữ, đơn vị giờ, loại nội dung, mô tả, rồi từng đoạn
/// chữ kèm giờ. Chỉ đọc giờ theo mili giây.
Lyrics? _syncedLyrics(Uint8List content) {
  if (content.length < 7 || content[4] != 2 || content[5] > 2) return null;
  final encoding = content[0];
  final gap = _isWide(encoding) ? 2 : 1;
  final parts = <(String, Duration)>[];
  for (var at = _endOfString(encoding, content, 6) + gap; ;) {
    final end = _endOfString(encoding, content, at);
    if (end + gap + 4 > content.length) break;
    parts.add((
      _string(encoding, content, at, end),
      Duration(milliseconds: content.uint32(end + gap)),
    ));
    at = end + gap + 4;
  }
  if (parts.isEmpty) return null;
  // Có file ghi giờ cho từng âm tiết và chỉ xuống dòng khi sang câu mới.
  final isBySyllable = parts.skip(1).any((p) => p.$1.startsWith(_newLine));
  final lines = <LyricLine>[];
  for (final (text, start) in parts) {
    final words = text.replaceAll(_newLine, isBySyllable ? '' : ' ');
    if (isBySyllable && lines.isNotEmpty && !text.startsWith(_newLine)) {
      final last = lines.removeLast();
      lines.add(LyricLine(last.text + words, start: last.start));
    } else {
      lines.add(LyricLine(isBySyllable ? words : words.trim(), start: start));
    }
  }
  return Lyrics.synced(lines);
}

final _newLine = RegExp(r'[\r\n]+');
