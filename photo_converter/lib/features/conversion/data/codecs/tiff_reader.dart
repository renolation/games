import 'dart:io';
import 'dart:typed_data';

import 'raw_photo.dart';

/// A TIFF variant this reader leaves to another decoder.
class TiffNotCovered implements Exception {
  const TiffNotCovered(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Reads the first picture of a TIFF with uncompressed, PackBits, LZW or ZIP
/// data, as stored, without turning it.
///
/// The decoder of the `image` package returns black or smeared pictures,
/// without an error, for ZIP files with a predictor. Photo editors write those
/// by default.
class TiffReader {
  TiffReader(this._file) : _view = ByteData.sublistView(_file) {
    if (_file.length < 8) throw const FormatException('Too short');
    _endian = _file[0] == 0x49 ? Endian.little : Endian.big;
    if (_view.getUint16(2, _endian) != 42) {
      throw const FormatException('Not a classic TIFF');
    }
    _readDirectory(_view.getUint32(4, _endian));
    width = _one(256);
    height = _one(257);
    if (width < 1 || height < 1) throw const FormatException('No size');
  }

  final Uint8List _file;
  final ByteData _view;
  late final Endian _endian;
  final _tags = <int, List<int>>{};
  late final int width;
  late final int height;
  bool hasMorePages = false;

  int get orientation => _one(274, 1);
  int get _compression => _one(259, 1);

  void _readDirectory(int at) {
    final count = _view.getUint16(at, _endian);
    for (var i = 0; i < count; i++) {
      final entry = at + 2 + i * 12;
      final tag = _view.getUint16(entry, _endian);
      final type = _view.getUint16(entry + 2, _endian);
      final length = _view.getUint32(entry + 4, _endian);
      final size = switch (type) {
        1 || 7 => 1,
        3 => 2,
        4 => 4,
        _ => 0,
      };
      if (size == 0 || length > _file.length) continue;
      final data = length * size <= 4
          ? entry + 8
          : _view.getUint32(entry + 8, _endian);
      _tags[tag] = [
        for (var n = 0; n < length; n++)
          switch (size) {
            1 => _file[data + n],
            2 => _view.getUint16(data + n * 2, _endian),
            _ => _view.getUint32(data + n * 4, _endian),
          },
      ];
    }
    final next = at + 2 + count * 12;
    hasMorePages =
        next + 4 <= _file.length && _view.getUint32(next, _endian) != 0;
  }

  int _one(int tag, [int? fallback]) =>
      _tags[tag]?.firstOrNull ??
      fallback ??
      (throw FormatException('Tag $tag is missing'));

  RawPhoto read() {
    const covered = {1, 5, 8, 32773, 32946};
    if (!covered.contains(_compression)) {
      throw TiffNotCovered('compression $_compression');
    }
    final samples = _one(277, 1);
    final depths = _tags[258] ?? [1];
    final bits = depths.first;
    final predictor = _one(317, 1);
    final model = _one(262);
    final planar = _one(284, 1) == 2 && samples > 1;
    final needed = switch (model) {
      0 || 1 || 3 => 1,
      2 => 3,
      5 => 4,
      _ => throw TiffNotCovered('color model $model'),
    };
    if (samples < needed ||
        depths.any((d) => d != bits) ||
        !const {1, 2, 4, 8, 16}.contains(bits) ||
        (bits < 8 && samples > 1) ||
        (_tags[339] ?? [1]).any((f) => f != 1 && f != 4) ||
        !(predictor == 1 || predictor == 2 && bits >= 8) ||
        _one(266, 1) != 1) {
      throw TiffNotCovered('$samples samples, $bits bits, order $predictor');
    }

    final tiled = _tags.containsKey(322);
    final blockWidth = tiled ? _one(322) : width;
    final blockHeight = tiled
        ? _one(323)
        : _one(278, height).clamp(1, height).toInt();
    final offsets = _tags[tiled ? 324 : 273] ?? const [];
    final counts = _tags[tiled ? 325 : 279] ?? const [];
    final across = (width + blockWidth - 1) ~/ blockWidth;
    final down = (height + blockHeight - 1) ~/ blockHeight;
    final planes = planar ? samples : 1;
    final perBlock = planar ? 1 : samples;
    if (offsets.length < across * down * planes ||
        counts.length < across * down * planes) {
      throw const FormatException('Picture data is missing');
    }

    // Only the top 8 bits of every sample are kept.
    final values = Uint8List(width * height * samples);
    final rowBytes = (blockWidth * perBlock * bits + 7) ~/ 8;
    for (var plane = 0; plane < planes; plane++) {
      for (var index = 0; index < across * down; index++) {
        final top = index ~/ across * blockHeight;
        final left = index % across * blockWidth;
        final rows = tiled || top + blockHeight <= height
            ? blockHeight
            : height - top;
        final at = offsets[plane * across * down + index];
        final length = counts[plane * across * down + index];
        if (at + length > _file.length) {
          throw const FormatException('The file ends too early');
        }
        final data = _unpack(
          Uint8List.sublistView(_file, at, at + length),
          rowBytes * rows,
        );
        if (predictor == 2) _addNeighbors(data, rowBytes, perBlock, bits);
        for (var y = 0; y < rows && top + y < height; y++) {
          for (var x = 0; x < blockWidth && left + x < width; x++) {
            final to = ((top + y) * width + left + x) * samples + plane;
            for (var s = 0; s < perBlock; s++) {
              values[to + s] = _sample(
                data,
                y * rowBytes,
                x * perBlock + s,
                bits,
              );
            }
          }
        }
      }
    }
    return _colors(values, samples, model, bits, needed);
  }

  int _sample(Uint8List data, int row, int index, int bits) {
    if (bits == 8) return data[row + index];
    if (bits == 16) {
      return data[row + index * 2 + (_endian == Endian.little ? 1 : 0)];
    }
    final position = index * bits;
    final shift = 8 - bits - position % 8;
    return (data[row + position ~/ 8] >> shift) & ((1 << bits) - 1);
  }

  void _addNeighbors(Uint8List data, int rowBytes, int samples, int bits) {
    if (bits == 8) {
      for (var row = 0; row < data.length; row += rowBytes) {
        for (var i = row + samples; i < row + rowBytes; i++) {
          data[i] += data[i - samples];
        }
      }
      return;
    }
    final view = ByteData.sublistView(data);
    for (var row = 0; row < data.length; row += rowBytes) {
      for (var i = row + samples * 2; i < row + rowBytes; i += 2) {
        final sum =
            view.getUint16(i, _endian) +
            view.getUint16(i - samples * 2, _endian);
        view.setUint16(i, sum & 0xFFFF, _endian);
      }
    }
  }

  RawPhoto _colors(
    Uint8List values,
    int samples,
    int model,
    int bits,
    int needed,
  ) {
    // Only a channel marked as transparency is one: 1 multiplied in, 2 not.
    final extra = _tags[338]?.firstOrNull ?? 0;
    final hasAlpha = samples > needed && (extra == 1 || extra == 2);
    final palette = model == 3 ? _tags[320] : null;
    final size = 1 << bits;
    if (model == 3 && (palette == null || palette.length < size * 3)) {
      throw const FormatException('The palette is missing');
    }
    final scale = bits < 8 ? 255 ~/ (size - 1) : 1;
    final rgba = Uint8List(width * height * 4);
    for (var from = 0, to = 0; to < rgba.length; from += samples, to += 4) {
      final v = values[from];
      switch (model) {
        case 0:
          rgba.fillRange(to, to + 3, 255 - v * scale);
        case 1:
          rgba.fillRange(to, to + 3, v * scale);
        case 2:
          rgba[to] = v;
          rgba[to + 1] = values[from + 1];
          rgba[to + 2] = values[from + 2];
        case 3:
          if (bits == 16) throw const TiffNotCovered('16-bit palette');
          for (var c = 0; c < 3; c++) {
            rgba[to + c] = palette![c * size + v] >> 8;
          }
        case 5:
          final light = 255 - values[from + 3];
          for (var c = 0; c < 3; c++) {
            rgba[to + c] = (255 - values[from + c]) * light ~/ 255;
          }
      }
      final a = hasAlpha ? values[from + needed] : 255;
      if (extra == 1 && a > 0 && a < 255) {
        for (var c = 0; c < 3; c++) {
          rgba[to + c] = (rgba[to + c] * 255 ~/ a).clamp(0, 255);
        }
      }
      rgba[to + 3] = a;
    }
    return RawPhoto(width: width, height: height, rgba: rgba);
  }

  Uint8List _unpack(Uint8List data, int size) {
    final out = switch (_compression) {
      1 => Uint8List.fromList(data),
      5 => _lzw(data, size),
      32773 => _packBits(data, size),
      _ => _inflate(data, size),
    };
    if (out.length < size) {
      throw const FormatException('The picture data is incomplete');
    }
    return out.length == size ? out : Uint8List.sublistView(out, 0, size);
  }

  static Uint8List _inflate(Uint8List data, int size) {
    final filter = RawZLibFilter.inflateFilter()..process(data, 0, data.length);
    final out = Uint8List(size);
    var length = 0;
    // Stops at the expected size, so a tiny file cannot fill the memory.
    while (length < size) {
      final part = filter.processed(end: true);
      if (part == null || part.isEmpty) break;
      final take = part.length < size - length ? part.length : size - length;
      out.setRange(length, length + take, part);
      length += take;
    }
    return Uint8List.sublistView(out, 0, length);
  }

  static Uint8List _packBits(Uint8List data, int size) {
    final out = Uint8List(size);
    var from = 0, to = 0;
    while (from < data.length && to < size) {
      final n = data[from++];
      if (n < 128) {
        for (var i = 0; i <= n && to < size && from < data.length; i++) {
          out[to++] = data[from++];
        }
      } else if (n > 128 && from < data.length) {
        final value = data[from++];
        for (var i = 0; i < 257 - n && to < size; i++) {
          out[to++] = value;
        }
      }
    }
    return Uint8List.sublistView(out, 0, to);
  }

  static Uint8List _lzw(Uint8List data, int size) {
    const clear = 256, end = 257;
    final out = Uint8List(size);
    // Every code stands for a run that is already in the output.
    final starts = Int32List(4096), lengths = Int32List(4096);
    var next = 258, bits = 9, previous = -1;
    var previousStart = 0, previousLength = 0;
    var buffer = 0, available = 0, from = 0, to = 0;
    while (to < size) {
      while (available < bits) {
        if (from >= data.length) return Uint8List.sublistView(out, 0, to);
        buffer = ((buffer << 8) | data[from++]) & 0xFFFFFFF;
        available += 8;
      }
      final code = (buffer >> (available - bits)) & ((1 << bits) - 1);
      available -= bits;
      if (code == end) break;
      if (code == clear) {
        next = 258;
        bits = 9;
        previous = -1;
        continue;
      }
      final start = to;
      if (code < 256) {
        out[to++] = code;
      } else {
        final known = code < next;
        if (!known && (code != next || previous < 0)) {
          throw const FormatException('Broken LZW data');
        }
        final at = known ? starts[code] : previousStart;
        final length = known ? lengths[code] : previousLength + 1;
        for (var i = 0; i < length && to < size; i++, to++) {
          out[to] = out[at + i];
        }
      }
      if (previous >= 0 && next < 4096) {
        starts[next] = previousStart;
        lengths[next] = previousLength + 1;
        next++;
      }
      // TIFF switches to longer codes one code early.
      if (next >= (1 << bits) - 1 && bits < 12) bits++;
      previous = code;
      previousStart = start;
      previousLength = to - start;
    }
    return Uint8List.sublistView(out, 0, to);
  }
}
