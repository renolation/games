class ServerAccount {
  const ServerAccount({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.userName,
    required this.product,
    this.lastSyncAt,
  });

  final String id;
  final String name;
  final Uri baseUrl;

  /// Trống khi đăng nhập bằng API key và server không cho biết tên.
  final String userName;

  /// Tên phần mềm server tự khai, ví dụ "navidrome".
  final String product;
  final DateTime? lastSyncAt;

  bool get isSecure => baseUrl.scheme == 'https';
}
