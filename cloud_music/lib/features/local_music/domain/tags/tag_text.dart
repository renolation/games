import 'dart:convert';
import 'dart:typed_data';

/// Chữ không ghi rõ bảng mã: nhiều phần mềm ghi UTF-8 vào chỗ quy định là
/// Latin-1, và chữ Latin-1 có dấu gần như không bao giờ tình cờ đúng UTF-8.
String decodeUnmarkedText(Uint8List bytes) {
  if (bytes.length >= 2) {
    if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
      return decodeUtf16(bytes, Endian.little);
    }
    if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
      return decodeUtf16(bytes, Endian.big);
    }
  }
  try {
    return _withoutMark(utf8.decode(bytes));
  } on FormatException {
    return latin1.decode(bytes);
  }
}

/// Dấu thứ tự byte ở đầu chữ, nếu có, thắng [endian].
String decodeUtf16(Uint8List bytes, Endian endian) {
  final data = ByteData.sublistView(bytes);
  final units = [
    for (var i = 0; i + 1 < bytes.length; i += 2) data.getUint16(i, endian),
  ];
  if (units.isNotEmpty && units.first == 0xFFFE) {
    return decodeUtf16(
      Uint8List.sublistView(bytes, 2),
      endian == Endian.big ? Endian.little : Endian.big,
    );
  }
  return _withoutMark(String.fromCharCodes(units));
}

String _withoutMark(String text) =>
    text.startsWith('\uFEFF') ? text.substring(1) : text;
