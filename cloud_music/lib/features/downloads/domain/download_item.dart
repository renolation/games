import '../../library/domain/entities/track.dart';

enum DownloadStatus {
  queued,
  running,
  done,

  /// Tải thiếu hoặc file biến mất, cần thử lại.
  failed,
}

class DownloadItem {
  const DownloadItem({
    required this.track,
    required this.status,
    required this.sizeBytes,
  });

  final Track track;
  final DownloadStatus status;

  /// Kích thước trên máy, bằng 0 khi chưa tải xong.
  final int sizeBytes;
}

/// Vì sao hàng chờ tải đang đứng yên.
enum DownloadHold { none, waitingForWifi, waitingForNetwork, diskFull }

/// Các bài đã tải hoặc đang tải của một album.
class DownloadGroup {
  DownloadGroup(this.items);

  final List<DownloadItem> items;

  Track get first => items.first.track;
  int get total => items.length;
  int count(DownloadStatus status) =>
      items.where((i) => i.status == status).length;
  int get done => count(DownloadStatus.done);
  int get failed => count(DownloadStatus.failed);
  bool get isActive =>
      items.any((i) => i.status.index <= DownloadStatus.running.index);

  /// Gom theo album. Album đang tải và album lỗi đứng trước.
  static List<DownloadGroup> from(List<DownloadItem> items) {
    final byAlbum = <Object, List<DownloadItem>>{};
    for (final item in items) {
      byAlbum
          .putIfAbsent(item.track.albumKey ?? item.track.key, () => [])
          .add(item);
    }
    int rank(DownloadGroup g) => g.isActive ? 0 : (g.failed > 0 ? 1 : 2);
    final groups = byAlbum.values.map(DownloadGroup.new).toList();
    final indexed = groups.indexed.toList()
      ..sort((a, b) {
        final byRank = rank(a.$2).compareTo(rank(b.$2));
        return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
      });
    return [for (final (_, group) in indexed) group];
  }
}
