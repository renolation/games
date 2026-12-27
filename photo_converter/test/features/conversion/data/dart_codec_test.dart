import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photo_converter/features/conversion/data/codecs/dart_codec.dart';
import 'package:photo_converter/features/conversion/data/codecs/raw_photo.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/sniff_format.dart';

const _limit = 100000000;
const _corners = [
  [255, 0, 0],
  [0, 255, 0],
  [0, 0, 255],
  [255, 255, 0],
];

/// The test picture: colored corners, gray in the middle.
List<int> _pattern(int x, int y, int width, int height) {
  final left = x < 16, right = x >= width - 16;
  final top = y < 16, bottom = y >= height - 16;
  if (top && left) return _corners[0];
  if (top && right) return _corners[1];
  if (bottom && left) return _corners[2];
  if (bottom && right) return _corners[3];
  return [128, 128, 128];
}

RawPhoto _photo(int width, int height, {int alpha = 255}) {
  final rgba = Uint8List(width * height * 4);
  for (var y = 0, i = 0; y < height; y++) {
    for (var x = 0; x < width; x++, i += 4) {
      rgba
        ..setAll(i, _pattern(x, y, width, height))
        ..[i + 3] = alpha;
    }
  }
  return RawPhoto(width: width, height: height, rgba: rgba);
}

List<int> _at(RawPhoto p, int x, int y) =>
    p.rgba.sublist((y * p.width + x) * 4, (y * p.width + x) * 4 + 4);

void _expectPattern(RawPhoto p, {int width = 64, int height = 48, int by = 6}) {
  expect((p.width, p.height), (width, height));
  final points = [
    (8, 8),
    (width - 8, 8),
    (8, height - 8),
    (width - 8, height - 8),
    (width ~/ 2, height ~/ 2),
  ];
  for (final (i, (x, y)) in points.indexed) {
    final want = i < 4 ? _corners[i] : [128, 128, 128];
    final got = _at(p, x, y);
    for (var c = 0; c < 3; c++) {
      expect(got[c], closeTo(want[c], by), reason: 'point $i got $got');
    }
  }
}

Uint8List _fixture(String name) =>
    File('test/fixtures/$name').readAsBytesSync();

RawPhoto _decode(String name, PhotoFormat format) {
  final bytes = _fixture(name);
  expect(
    sniffFormat(bytes.sublist(0, bytes.length.clamp(0, 64)), name: name),
    format,
  );
  return decodeWithDart(bytes, format, maxPixels: _limit).photo;
}

void main() {
  group('reads files made by ImageMagick', () {
    const color = {
      'rgb_lzw.tiff': PhotoFormat.tiff,
      'rgb_deflate.tiff': PhotoFormat.tiff,
      'rgb_big_endian.tiff': PhotoFormat.tiff,
      'rgb16.tiff': PhotoFormat.tiff,
      'orientation6.tiff': PhotoFormat.tiff,
      'two_pages.tiff': PhotoFormat.tiff,
      'palette_lzw.tiff': PhotoFormat.tiff,
      'packbits.tiff': PhotoFormat.tiff,
      'planar.tiff': PhotoFormat.tiff,
      'tiled.tiff': PhotoFormat.tiff,
      'rgb16_deflate.tiff': PhotoFormat.tiff,
      'strips_lzw.tiff': PhotoFormat.tiff,
      'rle.tga': PhotoFormat.tga,
      'plain.tga': PhotoFormat.tga,
      'rgb.ppm': PhotoFormat.pnm,
      'ascii.ppm': PhotoFormat.pnm,
      'rgb16.ppm': PhotoFormat.pnm,
      'flat.psd': PhotoFormat.psd,
      'rgb16.psd': PhotoFormat.psd,
    };
    color.forEach((name, format) {
      test(name, () => _expectPattern(_decode(name, format)));
    });

    // Other color models come back a little different by nature.
    for (final (name, format) in [
      ('jpeg.tiff', PhotoFormat.tiff),
      ('cmyk.tiff', PhotoFormat.tiff),
    ]) {
      test(name, () => _expectPattern(_decode(name, format), by: 40));
    }

    test('layers of a PSD are not looked at', () {
      final psd = File('test/fixtures/flat.psd').readAsBytesSync();
      final view = ByteData.sublistView(psd);
      var at = 30 + view.getUint32(26);
      at += 4 + view.getUint32(at);
      final length = view.getUint32(at);
      expect(length, greaterThan(100));
      psd.fillRange(at + 6, at + 4 + length, 0x55);
      _expectPattern(
        decodeWithDart(psd, PhotoFormat.psd, maxPixels: _limit).photo,
      );
    });

    test('gray pictures stay gray', () {
      for (final (name, format) in [
        ('gray.tiff', PhotoFormat.tiff),
        ('gray.pgm', PhotoFormat.pnm),
      ]) {
        final p = _decode(name, format);
        final [r, g, b, a] = _at(p, 32, 24);
        expect([r, g, b], everyElement(closeTo(128, 3)), reason: name);
        expect(a, 255);
        final yellow = _at(p, 60, 44)[0], blue = _at(p, 4, 44)[0];
        expect(yellow, greaterThan(blue + 100), reason: name);
      }
    });

    test('black and white pictures', () {
      for (final (name, format) in [
        ('bilevel_g4.tiff', PhotoFormat.tiff),
        ('bw.pbm', PhotoFormat.pnm),
      ]) {
        final p = _decode(name, format);
        // Yellow is light and blue is dark.
        expect(_at(p, 60, 44).take(3), [255, 255, 255], reason: name);
        expect(_at(p, 4, 44).take(3), [0, 0, 0], reason: name);
      }
    });

    test('transparency in TGA is kept', () {
      final p = _decode('alpha.tga', PhotoFormat.tga);
      expect(_at(p, 8, 8), [255, 0, 0, closeTo(128, 1)]);
    });

    test('the largest picture of an ICO is used', () {
      final p = _decode('two_sizes.ico', PhotoFormat.ico);
      expect((p.width, p.height), (48, 48));
      expect(_at(p, 8, 8), [255, 0, 0, 255]);
    });
  });

  test('a TIFF with more pages says so', () {
    bool more(String name) => decodeWithDart(
      _fixture(name),
      PhotoFormat.tiff,
      maxPixels: _limit,
    ).moreFrames;
    expect(more('two_pages.tiff'), isTrue);
    expect(more('rgb_lzw.tiff'), isFalse);
  });

  test('EXR light values become screen values', () {
    _expectPattern(_decode('half_zip.exr', PhotoFormat.exr));
  });

  group('writes', () {
    img.Image read(Uint8List bytes) => img.decodeImage(bytes)!;

    for (final format in [
      PhotoFormat.tiff,
      PhotoFormat.gif,
      PhotoFormat.bmp,
      PhotoFormat.ico,
      PhotoFormat.tga,
    ]) {
      test('${format.label} that reads back the same', () {
        final bytes = encodeWithDart(
          _photo(64, 48),
          format,
          const PhotoMetadata(),
        );
        expect(
          sniffFormat(bytes.sublist(0, 64), name: 'a.${format.extension}'),
          format,
        );
        final image = format == PhotoFormat.tga
            ? img.decodeTga(bytes)!
            : read(bytes);
        for (final (x, y, want) in [
          (8, 8, _corners[0]),
          (56, 8, _corners[1]),
          (8, 40, _corners[2]),
          (56, 40, _corners[3]),
        ]) {
          final p = image.getPixel(x, y);
          expect(
            [p.r, p.g, p.b],
            [for (final v in want) closeTo(v, 8)],
            reason: '$x,$y',
          );
        }
      });
    }

    test('ICO no longer than 256 pixels, with the same shape', () {
      final wide = read(
        encodeWithDart(
          _photo(1000, 500),
          PhotoFormat.ico,
          const PhotoMetadata(),
        ),
      );
      expect((wide.width, wide.height), (256, 128));
      final thin = read(
        encodeWithDart(
          _photo(16, 5000),
          PhotoFormat.ico,
          const PhotoMetadata(),
        ),
      );
      expect((thin.width, thin.height), (1, 256));
    });

    test('transparent pixels on white in BMP', () {
      final image = read(
        encodeWithDart(
          _photo(64, 48, alpha: 0),
          PhotoFormat.bmp,
          const PhotoMetadata(),
        ),
      );
      final p = image.getPixel(8, 8);
      expect([p.r, p.g, p.b], [255, 255, 255]);
    });

    test('transparent pixels stay transparent in TIFF, ICO and TGA', () {
      for (final format in [
        PhotoFormat.tiff,
        PhotoFormat.ico,
        PhotoFormat.tga,
      ]) {
        final bytes = encodeWithDart(
          _photo(64, 48, alpha: 100),
          format,
          const PhotoMetadata(),
        );
        final p = decodeWithDart(bytes, format, maxPixels: _limit).photo;
        expect(_at(p, 8, 8), [255, 0, 0, 100], reason: format.label);
      }
    });

    test('date, place and camera in TIFF', () {
      const facts = PhotoMetadata(
        dateTimeOriginal: '2020:02:29 08:15:30',
        offsetTimeOriginal: '+07:00',
        latitude: -10.76262,
        longitude: 106.66017,
        altitude: -3.5,
        make: 'Sample',
        model: 'Máy ảnh',
      );
      final bytes = encodeWithDart(_photo(64, 48), PhotoFormat.tiff, facts);
      final got = decodeWithDart(
        bytes,
        PhotoFormat.tiff,
        maxPixels: _limit,
      ).metadata;
      expect(got.dateTimeOriginal, facts.dateTimeOriginal);
      expect(got.offsetTimeOriginal, '+07:00');
      expect(got.latitude, closeTo(-10.76262, 1e-6));
      expect(got.longitude, closeTo(106.66017, 1e-6));
      expect(got.altitude, closeTo(-3.5, 0.01));
      expect(got.make, 'Sample');
    });
  });

  group('refuses', () {
    test('Photoshop color models the decoder does not know', () {
      for (final name in ['cmyk.psd', 'palette.psd']) {
        expect(
          () => _decode(name, PhotoFormat.psd),
          throwsA(isA<UnsupportedVariant>()),
          reason: name,
        );
      }
    });

    test('broken files with a reason instead of a crash', () {
      for (final name in [
        'rgb_lzw.tiff',
        'flat.psd',
        'two_sizes.ico',
        'rgb.ppm',
      ]) {
        final whole = _fixture(name);
        final format = sniffFormat(whole.sublist(0, 64), name: name)!;
        for (final part in [0, 10, 64, whole.length ~/ 3]) {
          try {
            decodeWithDart(
              Uint8List.sublistView(whole, 0, part),
              format,
              maxPixels: _limit,
            );
          } on UnreadablePhoto {
            continue;
          }
          fail('$name cut to $part bytes was accepted');
        }
      }
    });

    test('pictures over the limit before decoding them', () {
      expect(
        () => decodeWithDart(
          _fixture('rgb_lzw.tiff'),
          PhotoFormat.tiff,
          maxPixels: 64 * 48 - 1,
        ),
        throwsA(isA<PhotoTooLarge>()),
      );
    });
  });
}
