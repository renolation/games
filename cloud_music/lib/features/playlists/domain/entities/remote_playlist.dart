/// Playlist như server trả về.
class RemotePlaylist {
  const RemotePlaylist({
    required this.id,
    required this.name,
    required this.readOnly,
    required this.songCount,
    required this.duration,
    this.trackIds = const [],
  });

  final String id;
  final String name;
  final bool readOnly;
  final int songCount;
  final Duration duration;

  /// Theo đúng thứ tự trên server. Trống khi lấy từ danh sách playlist.
  final List<String> trackIds;
}
