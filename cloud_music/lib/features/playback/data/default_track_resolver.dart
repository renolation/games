import '../../downloads/domain/download_repository.dart';
import '../../library/domain/entities/track.dart';
import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import '../domain/track_resolver.dart';

class DefaultTrackResolver implements TrackResolver {
  DefaultTrackResolver({
    required this._downloads,
    required this._sourceOf,
    required this._serverOf,
  });

  final DownloadRepository _downloads;
  final MusicSource? Function(String accountId) _sourceOf;
  final ServerSource? Function(String accountId) _serverOf;

  @override
  Future<PlayableSource?> resolve(Track track, {bool transcode = false}) async {
    final file = await _downloads.localFile(track.key);
    if (file != null) return PlayableSource(file, isLocal: true);
    final source = _sourceOf(track.key.accountId);
    if (source == null) return null;
    return PlayableSource(
      source.streamUri(track.key.id, transcode: transcode),
      isLocal: track.key.isLocal,
    );
  }

  @override
  Future<bool> isReachable(String accountId) async {
    final source = _serverOf(accountId);
    if (source == null) return false;
    try {
      await source.ping();
      return true;
    } on SourceException catch (error) {
      // Server có trả lời, dù là từ chối: chờ thêm cũng không khác.
      return error.kind != SourceErrorKind.unreachable &&
          error.kind != SourceErrorKind.notSubsonic;
    }
  }
}
