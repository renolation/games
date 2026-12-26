enum SourceErrorKind {
  unreachable,
  certificate,
  credentials,
  apiKey,
  tokenUnsupported,
  unsupportedVersion,
  notAllowed,
  notFound,
  invalidAddress,
  notSubsonic,
  server,
  alreadyAdded,

  /// Chưa được phép đọc nhạc trong máy.
  phoneAccess,

  /// Hệ điều hành không trả được danh sách nhạc trong máy.
  phoneScan,
}

/// Lỗi từ một nguồn nhạc. Không mang URL hay nội dung trả về, vì URL có tham
/// số đăng nhập và lỗi có thể bị ghi vào log.
class SourceException implements Exception {
  const SourceException(this.kind);

  final SourceErrorKind kind;

  @override
  String toString() => 'SourceException(${kind.name})';
}
