import '../../library/domain/entities/track.dart';
import 'entities/lyrics.dart';

abstract interface class OnlineLyrics {
  /// Null khi dịch vụ không có lời của bài này. Ném lỗi khi không hỏi được.
  /// [isWanted] được hỏi ngay trước khi gửi: người dùng đã sang bài khác hoặc
  /// đã tắt tính năng thì không gửi gì nữa.
  Future<Lyrics?> find(Track track, {required bool Function() isWanted});
}

/// Dịch vụ bảo chờ, và thời gian chờ chưa hết.
class LyricsServiceBusy implements Exception {
  const LyricsServiceBusy();
}
