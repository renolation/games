/// Các cách đăng nhập. Hiện chỉ có [anonymous]; tên đã ghi ở server nên không
/// đổi.
enum IdentityKind { anonymous, google, facebook, apple }

/// Một cách đăng nhập vào [User].
typedef Identity = ({IdentityKind kind, DateTime linkedAt});

/// Người chơi ở server. Tiến trình không nằm ở đây mà ở nhân vật của từng
/// server.
class User {
  const User({
    required this.id,
    required this.publicCode,
    this.identities = const [],
  });

  final String id;

  /// Tám số người chơi đọc được cho người hỗ trợ.
  final String publicCode;
  final List<Identity> identities;

  /// Chưa có cách đăng nhập nào dùng được trên máy khác.
  bool get isAnonymous =>
      identities.every((it) => it.kind == IdentityKind.anonymous);
}
