/// [off] là game chơi trên máy như cũ, không có tài khoản. [test] dùng server
/// giả trong máy, [live] gọi server thật.
enum AccountMode { off, test, live }

/// Server giả giữ mọi thứ ngay trong máy, nên bản phát hành không bao giờ được
/// dùng, kể cả khi lỡ bật cờ lúc dựng.
AccountMode accountModeFor({
  required bool testFlag,
  required bool isRelease,
  Uri? apiUrl,
}) {
  if (apiUrl != null) return AccountMode.live;
  return testFlag && !isRelease ? AccountMode.test : AccountMode.off;
}

/// Địa chỉ server đặt lúc dựng; null khi trống hoặc không an toàn. Bí mật của
/// tài khoản đi qua đường này nên phải là https, chỉ trừ server chạy ngay trên
/// máy đang thử.
Uri? apiUrlFor(String raw, {required bool isRelease}) {
  final url = Uri.tryParse(raw);
  if (url == null || url.host.isEmpty) return null;
  final isLocal = const {'localhost', '127.0.0.1'}.contains(url.host);
  final isSafe =
      url.isScheme('https') || (url.isScheme('http') && isLocal && !isRelease);
  return isSafe ? url : null;
}
