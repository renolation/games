import '../../library/domain/entities/track.dart';

class PlayableSource {
  const PlayableSource(this.uri, {required this.isLocal});

  final Uri uri;
  final bool isLocal;
}

abstract interface class TrackResolver {
  /// File trong máy nếu đã tải, không thì địa chỉ trên server. Null khi không
  /// còn cách nào phát bài này.
  Future<PlayableSource?> resolve(Track track, {bool transcode = false});

  /// Thử hỏi server xem còn trả lời không.
  Future<bool> isReachable(String accountId);
}
