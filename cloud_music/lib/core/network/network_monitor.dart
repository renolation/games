enum NetworkKind { none, mobile, wifi }

/// Loại mạng đang dùng. Có mạng không có nghĩa là tới được server.
abstract interface class NetworkMonitor {
  NetworkKind get current;

  /// Chỉ phát khi [current] đổi.
  Stream<NetworkKind> get changes;
}
