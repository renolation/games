import '../../../sources/domain/entities/source_exception.dart';

class SyncStatus {
  const SyncStatus({this.isRunning = false, this.songs = 0, this.error});

  final bool isRunning;

  /// Số bài đã nhận trong lần đang chạy.
  final int songs;
  final SourceErrorKind? error;
}
