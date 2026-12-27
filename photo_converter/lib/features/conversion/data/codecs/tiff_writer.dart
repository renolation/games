import 'dart:convert';
import 'dart:typed_data';

import 'raw_photo.dart';

/// Writes an uncompressed baseline TIFF with date and location.
///
/// The encoder of the `image` package gives one bit depth for all channels and
/// stores the strip offset with a wrong type, which strict readers reject.
Uint8List encodeTiff(RawPhoto photo, PhotoMetadata metadata) {
  final alpha = photo.hasTransparency;
  final samples = alpha ? 4 : 3;
  final pixelBytes = photo.width * photo.height * samples;

  final gps = metadata.hasLocation
      ? _Ifd([
          _Entry.bytes(0, [2, 3, 0, 0]),
          _Entry.ascii(1, metadata.latitude! < 0 ? 'S' : 'N'),
          _Entry.rationals(2, _degrees(metadata.latitude!)),
          _Entry.ascii(3, metadata.longitude! < 0 ? 'W' : 'E'),
          _Entry.rationals(4, _degrees(metadata.longitude!)),
          if (metadata.altitude case final altitude?) ...[
            _Entry.bytes(5, [altitude < 0 ? 1 : 0]),
            _Entry.rationals(6, [((altitude.abs() * 100).round(), 100)]),
          ],
        ])
      : null;
  final date = metadata.dateTimeOriginal;
  final offset = metadata.offsetTimeOriginal;
  final exif = _Ifd([
    _Entry.undefined(0x9000, ascii.encode('0232')),
    if (date != null) ...[
      _Entry.ascii(0x9003, date),
      _Entry.ascii(0x9004, date),
    ],
    if (offset != null) ...[
      _Entry.ascii(0x9011, offset),
      _Entry.ascii(0x9012, offset),
    ],
  ]);

  final strip = _Entry.long(0x0111, 0);
  final exifPointer = _Entry.long(0x8769, 0);
  final gpsPointer = _Entry.long(0x8825, 0);
  final main = _Ifd([
    _Entry.long(0x0100, photo.width),
    _Entry.long(0x0101, photo.height),
    _Entry.shorts(0x0102, List.filled(samples, 8)),
    _Entry.shorts(0x0103, [1]), // no compression
    _Entry.shorts(0x0106, [2]), // RGB
    if (metadata.make case final make?) _Entry.ascii(0x010F, make),
    if (metadata.model case final model?) _Entry.ascii(0x0110, model),
    strip,
    _Entry.shorts(0x0112, [1]), // upright
    _Entry.shorts(0x0115, [samples]),
    _Entry.long(0x0116, photo.height),
    _Entry.long(0x0117, pixelBytes),
    _Entry.rationals(0x011A, [(72, 1)]),
    _Entry.rationals(0x011B, [(72, 1)]),
    _Entry.shorts(0x011C, [1]),
    _Entry.shorts(0x0128, [2]),
    if (date != null) _Entry.ascii(0x0132, date),
    if (alpha) _Entry.shorts(0x0152, [2]), // alpha not multiplied in
    exifPointer,
    if (gps != null) gpsPointer,
  ]);

  final exifAt = 8 + main.length;
  final gpsAt = exifAt + exif.length;
  final pixelsAt = gpsAt + (gps?.length ?? 0);
  exifPointer.setLong(exifAt);
  gpsPointer.setLong(gpsAt);
  strip.setLong(pixelsAt);

  final file = Uint8List(pixelsAt + pixelBytes);
  file.setAll(0, [0x49, 0x49, 0x2A, 0, 8, 0, 0, 0]);
  main.write(file, 8);
  exif.write(file, exifAt);
  gps?.write(file, gpsAt);
  final rgba = photo.rgba;
  if (alpha) {
    file.setAll(pixelsAt, rgba);
  } else {
    var to = pixelsAt;
    for (var from = 0; from < rgba.length; from += 4) {
      file[to++] = rgba[from];
      file[to++] = rgba[from + 1];
      file[to++] = rgba[from + 2];
    }
  }
  return file;
}

List<(int, int)> _degrees(double value) {
  // Rounded once as a whole, so that seconds never come out as 60.
  final total = (value.abs() * 3600 * 10000).round();
  final minutes = total ~/ 600000;
  return [(minutes ~/ 60, 1), (minutes % 60, 1), (total % 600000, 10000)];
}

/// One tag. Values are little endian.
class _Entry {
  _Entry(this.tag, this.type, this.count, this.data);

  factory _Entry.bytes(int tag, List<int> v) =>
      _Entry(tag, 1, v.length, Uint8List.fromList(v));
  factory _Entry.undefined(int tag, List<int> v) =>
      _Entry(tag, 7, v.length, Uint8List.fromList(v));
  factory _Entry.ascii(int tag, String v) {
    final data = Uint8List.fromList([...utf8.encode(v), 0]);
    return _Entry(tag, 2, data.length, data);
  }
  factory _Entry.shorts(int tag, List<int> v) {
    final data = ByteData(v.length * 2);
    for (final (i, n) in v.indexed) {
      data.setUint16(i * 2, n, Endian.little);
    }
    return _Entry(tag, 3, v.length, data.buffer.asUint8List());
  }
  factory _Entry.long(int tag, int v) =>
      _Entry(tag, 4, 1, Uint8List(4))..setLong(v);
  factory _Entry.rationals(int tag, List<(int, int)> v) {
    final data = ByteData(v.length * 8);
    for (final (i, (top, bottom)) in v.indexed) {
      data
        ..setUint32(i * 8, top, Endian.little)
        ..setUint32(i * 8 + 4, bottom, Endian.little);
    }
    return _Entry(tag, 5, v.length, data.buffer.asUint8List());
  }

  final int tag;
  final int type;
  final int count;
  final Uint8List data;

  void setLong(int v) =>
      ByteData.sublistView(data).setUint32(0, v, Endian.little);
}

class _Ifd {
  _Ifd(this.entries);

  /// Must be in rising order of tag.
  final List<_Entry> entries;

  int get _tableLength => 2 + entries.length * 12 + 4;

  int get length =>
      _tableLength + entries.fold(0, (sum, e) => sum + _outside(e));

  static int _outside(_Entry e) =>
      e.data.length <= 4 ? 0 : e.data.length + e.data.length % 2;

  void write(Uint8List file, int at) {
    final view = ByteData.sublistView(file);
    view.setUint16(at, entries.length, Endian.little);
    var entryAt = at + 2;
    var dataAt = at + _tableLength;
    for (final e in entries) {
      view
        ..setUint16(entryAt, e.tag, Endian.little)
        ..setUint16(entryAt + 2, e.type, Endian.little)
        ..setUint32(entryAt + 4, e.count, Endian.little);
      if (e.data.length <= 4) {
        file.setAll(entryAt + 8, e.data);
      } else {
        view.setUint32(entryAt + 8, dataAt, Endian.little);
        file.setAll(dataAt, e.data);
        dataAt += _outside(e);
      }
      entryAt += 12;
    }
  }
}
