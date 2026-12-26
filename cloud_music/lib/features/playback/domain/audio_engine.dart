enum EnginePhase { idle, loading, buffering, ready, completed }

class EngineStatus {
  const EngineStatus({
    this.phase = EnginePhase.idle,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.buffered = Duration.zero,
    this.duration,
  });

  final EnginePhase phase;
  final bool isPlaying;
  final Duration position;
  final Duration buffered;
  final Duration? duration;
}

enum EngineFailure {
  /// Bộ phát nói rõ là không có mạng hoặc rớt kết nối: bài không hỏng.
  network,

  /// Không giải mã được, server từ chối, hoặc không rõ lý do.
  other,
}

/// Bộ phát âm thanh. Chỉ giữ bài đang phát và bài kế để nối liền; hàng đợi và
/// mọi luật nằm ở `PlaybackController`.
abstract interface class AudioEngine {
  EngineStatus get status;

  /// Phát lại mỗi khi trạng thái đổi, và đều đặn khi đang phát.
  Stream<EngineStatus> get statuses;

  /// Đã tự chuyển sang bài kế đưa vào bằng [setNext].
  Stream<void> get advanced;

  /// Không phát tiếp được bài hiện tại. Sau lỗi phải gọi [load] lại.
  Stream<EngineFailure> get failures;

  /// Thay những gì đang phát. Lỗi báo qua [failures], không ném ra.
  Future<void> load(
    Uri source, {
    required Duration position,
    required bool play,
  });

  Future<void> setNext(Uri? source);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> stop();
}
