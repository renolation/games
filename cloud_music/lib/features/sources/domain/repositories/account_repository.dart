import '../entities/credentials.dart';
import '../entities/server_account.dart';
import '../entities/server_info.dart';
import '../music_source.dart';

abstract interface class AccountRepository {
  List<ServerAccount> get accounts;
  Stream<List<ServerAccount>> get changes;

  /// Null khi chưa có tài khoản này, hoặc máy không còn giữ thông tin đăng nhập.
  ServerSource? sourceOf(String accountId);

  Future<ServerInfo> check(Uri baseUrl, Credentials credentials);

  /// Kiểm tra rồi lưu. Ném `SourceException` khi không đăng nhập được.
  Future<ServerAccount> add(Uri baseUrl, Credentials credentials);

  /// Xóa tài khoản, thông tin đăng nhập và thư viện của nó trong máy.
  Future<void> remove(String accountId);
}
