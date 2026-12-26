import 'dart:math';
import 'dart:typed_data';

/// Đọc tối đa `length` byte từ `offset`. Hết file thì trả về ngắn hơn.
typedef ReadBytes = Future<Uint8List> Function(int offset, int length);

/// Đọc nhảy cóc trong file lớn mà không gọi hệ điều hành cho từng vài byte.
class FileReader {
  FileReader(this._read, {this.chunkSize = 64 * 1024});

  final ReadBytes _read;
  final int chunkSize;

  var _chunk = Uint8List(0);
  int _chunkStart = 0;

  /// Null khi file không đủ [length] byte từ [offset].
  Future<Uint8List?> bytes(int offset, int length) async {
    if (offset < 0 || length < 0) return null;
    final isCached =
        offset >= _chunkStart && offset + length <= _chunkStart + _chunk.length;
    if (!isCached) {
      _chunk = await _read(offset, max(length, chunkSize));
      _chunkStart = offset;
      if (_chunk.length < length) return null;
    }
    final from = offset - _chunkStart;
    return Uint8List.sublistView(_chunk, from, from + length);
  }
}

extension ByteFields on Uint8List {
  int uint32(int at, [Endian endian = Endian.big]) =>
      ByteData.sublistView(this).getUint32(at, endian);

  /// Độ dài 64 bit. Số quá lớn hoặc âm trả về -1, vì không file nào dài vậy.
  int uint64(int at, [Endian endian = Endian.big]) {
    final high = uint32(endian == Endian.big ? at : at + 4, endian);
    final low = uint32(endian == Endian.big ? at + 4 : at, endian);
    return high > 0xFFFF ? -1 : high * 0x100000000 + low;
  }

  /// Mã bốn chữ cái ở đầu một khối.
  String code(int at) => String.fromCharCodes(this, at, at + 4);
}
