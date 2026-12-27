import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/sniff_format.dart';

Uint8List _iso(String major, List<String> brands) {
  final size = 16 + brands.length * 4;
  return Uint8List.fromList([
    0, 0, 0, size, //
    ...ascii.encode('ftyp$major'),
    0, 0, 0, 0,
    for (final b in brands) ...ascii.encode(b),
    ...ascii.encode('metaavif'),
  ]);
}

void main() {
  group('sniffFormat', () {
    final cases = <String, (Uint8List, PhotoFormat?)>{
      'JPG': (Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]), PhotoFormat.jpg),
      'HEIC': (_iso('heic', ['mif1', 'heic']), PhotoFormat.heic),
      'HEIF with a general brand': (_iso('mif1', ['heic']), PhotoFormat.heic),
      'AVIF listing the general brand': (
        _iso('avif', ['mif1', 'miaf']),
        PhotoFormat.avif,
      ),
      'MP4 video': (_iso('isom', ['mp41']), null),
      'WebP': (ascii.encode('RIFF1234WEBPVP8 '), PhotoFormat.webp),
      'WAV sound': (ascii.encode('RIFF1234WAVEfmt '), null),
      'plain text': (ascii.encode('not an image'), null),
      'PPM': (ascii.encode('P6\n10 10\n255\n'), PhotoFormat.pnm),
      'text starting with P6': (ascii.encode('P6 is a gas'), PhotoFormat.pnm),
      'Canon RAW': (
        Uint8List.fromList([0x49, 0x49, 0x2A, 0, 16, 0, 0, 0, 0x43, 0x52]),
        null,
      ),
      'TIFF': (
        Uint8List.fromList([0x4D, 0x4D, 0, 0x2A, 0, 0, 0, 8]),
        PhotoFormat.tiff,
      ),
      'empty file': (Uint8List(0), null),
    };
    cases.forEach((name, c) {
      test(name, () => expect(sniffFormat(c.$1), c.$2));
    });

    test('the content wins over the file name', () {
      final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      expect(sniffFormat(png, name: 'photo.tga'), PhotoFormat.png);
    });

    test('TGA needs both a plausible header and the extension', () {
      final head = Uint8List(18)
        ..[2] = 2
        ..[12] = 8
        ..[14] = 8
        ..[16] = 24;
      expect(sniffFormat(head, name: 'a.TGA'), PhotoFormat.tga);
      expect(sniffFormat(head, name: 'a.bin'), isNull);
      expect(sniffFormat(Uint8List(18), name: 'a.tga'), isNull);
    });
  });

  group('PhotoFormat.guess', () {
    test('uses the MIME type first', () {
      expect(
        PhotoFormat.guess(mimeType: 'image/heif', name: 'a.jpg'),
        PhotoFormat.heic,
      );
    });
    test('uses the extension when there is no useful MIME type', () {
      for (final mime in [null, 'application/octet-stream']) {
        expect(
          PhotoFormat.guess(mimeType: mime, name: 'scan.TIF'),
          PhotoFormat.tiff,
        );
      }
    });
    test('does not claim formats the app cannot read', () {
      expect(
        PhotoFormat.guess(mimeType: 'image/x-adobe-dng', name: 'a.dng'),
        isNull,
      );
      expect(PhotoFormat.guess(name: 'IMG_1'), isNull);
    });
  });

  test('outputs are the nine formats of the first release', () {
    expect(PhotoFormat.outputs.map((f) => f.label), [
      'JPG', 'PNG', 'WebP', 'HEIC', 'TIFF', 'GIF', 'BMP', 'ICO', 'TGA', //
    ]);
  });
}
