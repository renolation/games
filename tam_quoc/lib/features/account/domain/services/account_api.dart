import '../entities/character.dart';
import '../entities/game_server.dart';
import '../entities/user.dart';

/// Lý do server từ chối. App dựa vào đây, không dựa vào câu chữ của server.
enum AccountError {
  /// Không tới được server, hoặc server đang lỗi.
  offline,

  /// Server đang bảo trì, xem [AccountException.until].
  maintenance,

  /// Phiên hết hạn, phải đăng nhập lại.
  sessionExpired,

  /// Bản trên server đã đổi từ lần đồng bộ trước.
  saveConflict,

  /// Bản trên server do bản game mới hơn ghi ra, bản này không đọc được.
  appTooOld,

  /// Cách đăng nhập đã thuộc tài khoản khác. Chờ có đăng nhập mạng xã hội.
  identityInUse,

  /// Không gỡ được cách đăng nhập cuối cùng. Chờ có đăng nhập mạng xã hội.
  lastIdentity,
}

class AccountException implements Exception {
  const AccountException(this.error, {this.until});

  final AccountError error;
  final DateTime? until;

  @override
  String toString() => 'AccountException(${error.name})';
}

/// Bản lưu nằm trên server. [revision] tăng một sau mỗi lần ghi.
typedef CloudSave = ({int revision, String payload, Character character});

/// Server của game. Mọi hàm có thể ném [AccountException].
abstract interface class AccountApi {
  /// Tạo tài khoản ẩn danh, hoặc vào lại tài khoản đã tạo bằng [secret].
  Future<User> signIn(String secret);

  Future<void> signOut();

  /// Xóa tài khoản đang đăng nhập cùng mọi nhân vật.
  Future<void> deleteUser();

  /// Chưa đăng nhập thì không có nhân vật nào trong danh sách.
  Future<List<ServerEntry>> servers();

  /// Vào server, tạo nhân vật nếu chưa có.
  Future<void> enter(String serverId);

  /// Bản lưu của nhân vật ở [serverId]; null khi chưa từng đồng bộ.
  Future<CloudSave?> pull(String serverId);

  /// Ghi đè bản [baseRevision] và trả về số bản mới. Bản trên server khác
  /// [baseRevision] thì ném [AccountError.saveConflict].
  Future<int> push(
    String serverId, {
    required int baseRevision,
    required String payload,
    required Character character,
  });
}
