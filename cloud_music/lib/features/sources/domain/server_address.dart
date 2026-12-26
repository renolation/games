import 'entities/source_exception.dart';

/// Đọc địa chỉ người dùng gõ. Thiếu giao thức thì coi là https; bỏ dấu `/`
/// thừa và phần `/rest` hay `/app` do chép từ trình duyệt.
Uri parseServerAddress(String input) {
  var text = input.trim();
  if (text.isEmpty) throw const SourceException(SourceErrorKind.invalidAddress);
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null ||
      (uri.scheme != 'https' && uri.scheme != 'http') ||
      uri.host.isEmpty ||
      uri.host.contains(' ') ||
      uri.host.contains('%') ||
      uri.userInfo.isNotEmpty) {
    throw const SourceException(SourceErrorKind.invalidAddress);
  }
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isNotEmpty && const {'rest', 'app'}.contains(segments.last)) {
    segments.removeLast();
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    pathSegments: segments.isEmpty ? null : segments,
  );
}
