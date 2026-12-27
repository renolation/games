import 'dart:typed_data';

import 'entities/photo_format.dart';

/// Bytes [sniffFormat] needs from the start of a file.
const sniffLength = 64;

/// Recognises a format from the first bytes of a file.
///
/// TGA has no signature. It is accepted only when every header field is
/// plausible and [name] ends in `.tga`.
PhotoFormat? sniffFormat(Uint8List head, {String name = ''}) {
  bool at(int offset, List<int> bytes) {
    if (head.length < offset + bytes.length) return false;
    for (var i = 0; i < bytes.length; i++) {
      if (head[offset + i] != bytes[i]) return false;
    }
    return true;
  }

  bool text(int offset, String value) => at(offset, value.codeUnits);

  if (at(0, [0xFF, 0xD8, 0xFF])) return PhotoFormat.jpg;
  if (at(0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return PhotoFormat.png;
  }
  if (text(0, 'GIF87a') || text(0, 'GIF89a')) return PhotoFormat.gif;
  if (text(0, 'RIFF') && text(8, 'WEBP')) return PhotoFormat.webp;
  if (text(4, 'ftyp')) return _isoBrand(head);
  if (text(0, 'BM') && head.length >= 14) return PhotoFormat.bmp;
  if (at(0, [0x49, 0x49, 0x2A, 0]) || at(0, [0x4D, 0x4D, 0, 0x2A])) {
    // CR2 shares the TIFF signature but holds RAW data.
    return text(8, 'CR') ? null : PhotoFormat.tiff;
  }
  if (text(0, '8BPS')) return PhotoFormat.psd;
  if (at(0, [0x76, 0x2F, 0x31, 0x01])) return PhotoFormat.exr;
  if (at(0, [0, 0, 1, 0]) && head.length > 5 && head[4] + head[5] > 0) {
    return PhotoFormat.ico;
  }
  if (head.length > 2 &&
      head[0] == 0x50 &&
      head[1] >= 0x31 &&
      head[1] <= 0x36 &&
      const [0x20, 0x09, 0x0A, 0x0D, 0x23].contains(head[2])) {
    return PhotoFormat.pnm;
  }
  if (name.toLowerCase().endsWith('.tga') && _looksLikeTga(head)) {
    return PhotoFormat.tga;
  }
  return null;
}

PhotoFormat? _isoBrand(Uint8List head) {
  if (head.length < 12) return null;
  final size = (head[0] << 24) | (head[1] << 16) | (head[2] << 8) | head[3];
  final end = size < head.length ? size : head.length;
  final brands = <String>[
    String.fromCharCodes(head, 8, 12),
    for (var i = 16; i + 4 <= end; i += 4) String.fromCharCodes(head, i, i + 4),
  ];
  // AVIF files also list the general `mif1` brand, so AVIF is asked first.
  if (brands.any(const {'avif', 'avis'}.contains)) return PhotoFormat.avif;
  const heif = {'heic', 'heix', 'heim', 'heis', 'hevc', 'hevx', 'mif1', 'msf1'};
  return brands.any(heif.contains) ? PhotoFormat.heic : null;
}

bool _looksLikeTga(Uint8List head) {
  if (head.length < 18) return false;
  final width = head[12] | (head[13] << 8);
  final height = head[14] | (head[15] << 8);
  return head[1] <= 1 &&
      const [1, 2, 3, 9, 10, 11].contains(head[2]) &&
      const [8, 15, 16, 24, 32].contains(head[16]) &&
      width > 0 &&
      height > 0;
}
