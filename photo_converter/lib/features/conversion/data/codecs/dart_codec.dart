import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/entities/photo_format.dart';
import 'raw_photo.dart';
import 'tiff_reader.dart';
import 'tiff_writer.dart';

/// The file is broken or uses a variant the decoder does not know.
class UnreadablePhoto implements Exception {
  const UnreadablePhoto(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The file is fine, but of a variant this app has no decoder for.
class UnsupportedVariant implements Exception {
  const UnsupportedVariant(this.message);

  final String message;

  @override
  String toString() => message;
}

class PhotoTooLarge implements Exception {
  const PhotoTooLarge(this.pixels);

  final int pixels;

  @override
  String toString() => '$pixels pixels';
}

typedef DecodedPhoto = ({
  RawPhoto photo,
  PhotoMetadata metadata,
  bool moreFrames,
});

/// Decodes a format of `Codec.dart`. Slow and heavy: call it in an isolate.
DecodedPhoto decodeWithDart(
  Uint8List bytes,
  PhotoFormat format, {
  required int maxPixels,
}) {
  try {
    return format == PhotoFormat.tiff
        ? _decodeTiff(bytes, maxPixels)
        : _decodeOther(bytes, format, maxPixels);
  } on PhotoTooLarge {
    rethrow;
  } on UnreadablePhoto {
    rethrow;
  } on UnsupportedVariant {
    rethrow;
  } on OutOfMemoryError {
    throw const PhotoTooLarge(0);
  } on Object catch (e) {
    // The decoders fail with range errors and the like on broken files.
    throw UnreadablePhoto('$e');
  }
}

DecodedPhoto _decodeTiff(Uint8List bytes, int maxPixels) {
  final reader = TiffReader(bytes);
  final pixels = reader.width * reader.height;
  if (pixels > maxPixels) throw PhotoTooLarge(pixels);
  final exif = img.ExifData.fromInputBuffer(img.InputBuffer(bytes));
  RawPhoto photo;
  try {
    photo = reader.read();
  } on TiffNotCovered catch (e) {
    // Fax and JPEG data are the variants the package reads correctly.
    const fax = {'compression 2', 'compression 3', 'compression 4'};
    if (!fax.contains(e.message) && e.message != 'compression 7') {
      throw UnsupportedVariant('TIFF ${e.message}');
    }
    final image = img.TiffDecoder().decode(bytes, frame: 0);
    if (image == null) throw const UnreadablePhoto('No image found');
    photo = _toRaw(image);
  }
  return (
    photo: _turn(photo, reader.orientation),
    metadata: _metadata(exif),
    moreFrames: reader.hasMorePages,
  );
}

RawPhoto _turn(RawPhoto photo, int orientation) {
  if (orientation < 2 || orientation > 8) return photo;
  final image = _toImage(photo, keepAlpha: true)
    ..exif.imageIfd.orientation = orientation;
  final turned = img.bakeOrientation(image);
  return RawPhoto(
    width: turned.width,
    height: turned.height,
    rgba: turned.toUint8List(),
  );
}

DecodedPhoto _decodeOther(Uint8List bytes, PhotoFormat format, int maxPixels) {
  final decoder = switch (format) {
    PhotoFormat.psd => img.PsdDecoder(),
    PhotoFormat.tga => img.TgaDecoder(),
    PhotoFormat.ico => img.IcoDecoder(),
    PhotoFormat.pnm => img.PnmDecoder(),
    PhotoFormat.exr => img.ExrDecoder(),
    _ => throw ArgumentError.value(format, 'format', 'not decoded in Dart'),
  };
  if (format == PhotoFormat.psd && bytes.length > 26) {
    final mode = bytes[24] << 8 | bytes[25];
    // Grey and RGB. The package gives up on the others without a reason.
    if (mode != 1 && mode != 3) throw UnsupportedVariant('PSD mode $mode');
    bytes = _withoutLayers(bytes);
  }
  final info = decoder.startDecode(bytes);
  if (info == null) throw const UnreadablePhoto('No image found');
  final pixels = info.width * info.height;
  if (pixels > maxPixels) throw PhotoTooLarge(pixels);
  final image = decoder is img.IcoDecoder
      ? decoder.decodeImageLargest(bytes)
      : decoder.decode(bytes, frame: 0);
  if (image == null) throw const UnreadablePhoto('No image found');
  return (
    photo: _toRaw(image),
    metadata: _metadata(image.exif),
    moreFrames: false,
  );
}

/// A PSD holds its layers and also the finished picture. The package returns
/// the picture, but reads every layer first and gives up on compressed ones.
Uint8List _withoutLayers(Uint8List psd) {
  final view = ByteData.sublistView(psd);
  // Header, then color table and resources, each with their length in front.
  var at = 26;
  for (var i = 0; i < 2; i++) {
    at += 4 + view.getUint32(at);
  }
  final layers = view.getUint32(at);
  if (layers == 0) return psd;
  final picture = at + 4 + layers;
  return Uint8List(at + 12 + psd.length - picture)
    ..setRange(0, at, psd)
    // An empty layer section: no layers and no mask, four zero bytes each.
    ..[at + 3] = 8
    ..setRange(at + 12, at + 12 + psd.length - picture, psd, picture);
}

/// Encodes to a format of `Codec.dart`.
Uint8List encodeWithDart(
  RawPhoto photo,
  PhotoFormat format,
  PhotoMetadata metadata,
) {
  if (format == PhotoFormat.tiff) return encodeTiff(photo, metadata);
  if (format == PhotoFormat.ico) return _encodeIco(photo);
  final keepAlpha = format.keepsTransparency && photo.hasTransparency;
  final image = _toImage(photo, keepAlpha: keepAlpha);
  return switch (format) {
    PhotoFormat.gif => img.encodeGif(
      _withExactPalette(image) ?? image,
      singleFrame: true,
      samplingFactor: (photo.width * photo.height ~/ 400000).clamp(1, 10),
    ),
    PhotoFormat.bmp => img.encodeBmp(image),
    PhotoFormat.tga => img.encodeTga(image),
    _ => throw ArgumentError.value(format, 'format', 'not encoded in Dart'),
  };
}

/// The picture with a palette of its own colors, or null when it has over 256.
/// Drawings stay exact this way: the palette search of the encoder can drop a
/// color when there are only a few.
img.Image? _withExactPalette(img.Image image) {
  final rgb = image.toUint8List();
  final indexes = <int, int>{};
  final pixels = Uint8List(rgb.length ~/ 3);
  for (var i = 0; i < pixels.length; i++) {
    final at = i * 3;
    final color = rgb[at] << 16 | rgb[at + 1] << 8 | rgb[at + 2];
    final index = indexes[color] ??= indexes.length;
    if (index > 255) return null;
    pixels[i] = index;
  }
  final palette = img.PaletteUint8(256, 3);
  indexes.forEach(
    (color, i) =>
        palette.setRgb(i, color >> 16, color >> 8 & 0xFF, color & 0xFF),
  );
  return img.Image.fromBytes(
    width: image.width,
    height: image.height,
    bytes: pixels.buffer,
    numChannels: 1,
    palette: palette,
    withPalette: true,
  );
}

Uint8List _encodeIco(RawPhoto photo) {
  final image = _toImage(photo, keepAlpha: true);
  final longest = max(photo.width, photo.height);
  final limit = PhotoFormat.ico.maxSide!;
  if (longest <= limit) return img.encodeIco(image, singleFrame: true);
  final scale = limit / longest;
  final small = img.copyResize(
    image,
    width: max(1, (photo.width * scale).round()),
    height: max(1, (photo.height * scale).round()),
    interpolation: img.Interpolation.average,
  );
  return img.encodeIco(small, singleFrame: true);
}

/// Puts transparent pixels on white when [keepAlpha] is false.
img.Image _toImage(RawPhoto photo, {required bool keepAlpha}) {
  final rgba = photo.rgba;
  if (keepAlpha) {
    return img.Image.fromBytes(
      width: photo.width,
      height: photo.height,
      bytes: rgba.buffer,
      bytesOffset: rgba.offsetInBytes,
      numChannels: 4,
    );
  }
  final rgb = flattenOnWhite(rgba);
  return img.Image.fromBytes(
    width: photo.width,
    height: photo.height,
    bytes: rgb.buffer,
    numChannels: 3,
  );
}

Uint8List flattenOnWhite(Uint8List rgba) {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  for (var from = 0, to = 0; from < rgba.length; from += 4) {
    final a = rgba[from + 3];
    for (var c = 0; c < 3; c++) {
      final v = rgba[from + c];
      rgb[to++] = a == 255 ? v : (v * a + 255 * (255 - a) + 127) ~/ 255;
    }
  }
  return rgb;
}

RawPhoto _toRaw(img.Image image) {
  final width = image.width;
  final height = image.height;
  final rgba = Uint8List(width * height * 4);
  final channels = image.palette?.numChannels ?? image.numChannels;
  final gray = channels < 3;
  final hasAlpha = channels == 2 || channels == 4;
  final linear = image.isHdrFormat && image.formatType == img.FormatType.float;
  final maxValue = image.maxChannelValue;
  int byte(num v) {
    if (linear) return _linearToSrgb(v.toDouble());
    if (maxValue == 255) return v.toInt();
    return (v * 255 / maxValue).round().clamp(0, 255);
  }

  var to = 0;
  for (final p in image) {
    rgba[to] = byte(p.r);
    rgba[to + 1] = byte(gray ? p.r : p.g);
    rgba[to + 2] = byte(gray ? p.r : p.b);
    // Alpha is never stored as light, so it is only scaled.
    rgba[to + 3] = hasAlpha ? (p.aNormalized * 255).round().clamp(0, 255) : 255;
    to += 4;
  }
  return RawPhoto(width: width, height: height, rgba: rgba);
}

/// EXR stores light, files for screens store sRGB. Values above 1 are clipped.
int _linearToSrgb(double v) {
  if (v.isNaN || v <= 0) return 0;
  if (v >= 1) return 255;
  final s = v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055;
  return (s * 255).round();
}

PhotoMetadata _metadata(img.ExifData exif) {
  String? text(img.IfdDirectory ifd, int tag) {
    final value = ifd[tag]?.toString().replaceAll('\u0000', '').trim();
    return value == null || value.isEmpty ? null : value;
  }

  double? degrees(int tag, int refTag, String negative) {
    final value = exif.gpsIfd[tag];
    if (value == null || value.length < 3) return null;
    final sum =
        value.toDouble() + value.toDouble(1) / 60 + value.toDouble(2) / 3600;
    if (!sum.isFinite) return null;
    final ref = text(exif.gpsIfd, refTag)?.toUpperCase();
    return ref == negative ? -sum : sum;
  }

  final altitude = exif.gpsIfd[6]?.toDouble();
  final below = exif.gpsIfd[5]?.toInt() == 1;
  return PhotoMetadata(
    // Plain TIFF files often have only the general date tag.
    dateTimeOriginal: text(exif.exifIfd, 0x9003) ?? text(exif.imageIfd, 0x0132),
    offsetTimeOriginal: text(exif.exifIfd, 0x9011),
    latitude: degrees(2, 1, 'S'),
    longitude: degrees(4, 3, 'W'),
    altitude: altitude == null || !altitude.isFinite
        ? null
        : (below ? -altitude : altitude),
    make: text(exif.imageIfd, 0x010F),
    model: text(exif.imageIfd, 0x0110),
  );
}
