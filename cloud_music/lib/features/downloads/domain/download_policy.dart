import '../../../core/network/network_monitor.dart';
import 'download_item.dart';

abstract final class DownloadPolicy {
  /// Một lần tải đầu và một lần tải lại.
  static const maxAttempts = 2;

  static DownloadHold holdFor(NetworkKind network, {required bool wifiOnly}) =>
      switch (network) {
        NetworkKind.none => DownloadHold.waitingForNetwork,
        NetworkKind.mobile when wifiOnly => DownloadHold.waitingForWifi,
        _ => DownloadHold.none,
      };

  /// [announced] là Content-Length của lần tải, [listed] là kích thước trong
  /// thư viện. Ưu tiên cái đầu: file trên server có thể đã đổi sau lần quét.
  static bool isComplete({
    required int received,
    required int? announced,
    required int? listed,
  }) {
    if (received == 0) return false;
    final expected = announced ?? listed;
    return expected == null || expected == received;
  }
}
