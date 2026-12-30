import 'user.dart';

/// Lần đồng bộ gần nhất của một nhân vật.
typedef SyncMark = ({int revision, int digest, DateTime time});

/// Một tài khoản đã dùng trên máy này. [key] do máy tự đặt để chơi được cả khi
/// chưa nối server lần nào.
class LocalAccount {
  const LocalAccount({
    required this.key,
    required this.secret,
    this.user,
    this.lastServerId,
    this.marks = const {},
  });

  final String key;

  /// Chìa khóa vào lại tài khoản ẩn danh.
  final String secret;

  /// Null khi chưa đăng ký được với server.
  final User? user;
  final String? lastServerId;

  /// Theo mã server.
  final Map<String, SyncMark> marks;

  /// Ngăn chứa bản lưu của nhân vật ở [serverId].
  String scopeOf(String serverId) => 'p.$key.$serverId.';

  LocalAccount copyWith({
    User? user,
    String? lastServerId,
    Map<String, SyncMark>? marks,
  }) => LocalAccount(
    key: key,
    secret: secret,
    user: user ?? this.user,
    lastServerId: lastServerId ?? this.lastServerId,
    marks: marks ?? this.marks,
  );
}

/// Mọi tài khoản máy này biết. Bất biến.
class DeviceAccounts {
  const DeviceAccounts({
    this.accounts = const [],
    this.activeKey,
    this.hasAdopted = false,
  });

  final List<LocalAccount> accounts;

  /// Null khi đã đăng xuất.
  final String? activeKey;

  /// Bản lưu có từ trước khi có tài khoản đã được chép vào một nhân vật.
  final bool hasAdopted;

  LocalAccount? get active =>
      accounts.where((it) => it.key == activeKey).firstOrNull;

  /// Tài khoản mà nút Chơi Ngay sẽ vào: đang dùng, hoặc vừa đăng xuất.
  LocalAccount? get next => active ?? accounts.lastOrNull;

  /// Thêm mới hoặc thay bản cùng mã, rồi dùng nó.
  DeviceAccounts use(LocalAccount account) => DeviceAccounts(
    accounts: [
      for (final it in accounts)
        if (it.key != account.key) it,
      account,
    ],
    activeKey: account.key,
    hasAdopted: hasAdopted,
  );

  DeviceAccounts signOut() =>
      DeviceAccounts(accounts: accounts, hasAdopted: hasAdopted);

  DeviceAccounts remove(String key) => DeviceAccounts(
    accounts: [
      for (final it in accounts)
        if (it.key != key) it,
    ],
    activeKey: activeKey == key ? null : activeKey,
    hasAdopted: hasAdopted,
  );

  DeviceAccounts adopted() => DeviceAccounts(
    accounts: accounts,
    activeKey: activeKey,
    hasAdopted: true,
  );
}
