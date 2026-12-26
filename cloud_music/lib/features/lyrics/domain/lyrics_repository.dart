import '../../library/domain/entities/track.dart';
import 'entities/lyrics.dart';

abstract interface class LyricsRepository {
  /// Null khi bài không có lời. Bài trong máy lấy lời từ file. Ném `SourceException` khi chưa từng lấy được
  /// và lần này cũng không hỏi được server.
  Future<Lyrics?> of(Track track);

  /// Lấy sẵn cho lúc offline. Không bao giờ ném lỗi.
  Future<void> prefetch(Track track);
}
