import '../../../library/domain/entities/media_key.dart';
import '../../../library/domain/entities/track.dart';
import '../entities/auto_playlist.dart';

class PlaySummary {
  const PlaySummary({required this.plays, this.lastPlayedAt});

  final int plays;
  final DateTime? lastPlayedAt;
}

abstract interface class AutoPlaylistRepository {
  Stream<List<Track>> watch(AutoPlaylist list, {required DateTime now});
  Stream<int> watchFavouriteCount();

  /// Ghi một lượt nghe. [isOnServer] khi server đã nhận lượt này.
  Future<void> recordPlay(
    MediaKey key,
    DateTime at, {
    required bool isOnServer,
  });

  /// Lượt nghe trên máy này cộng lượt server đang giữ.
  Future<PlaySummary> playsOf(MediaKey key);
}
