import '../../../library/domain/entities/track.dart';
import 'play_queue.dart';

enum PlayPhase {
  /// Chưa có bài nào, hoặc đang tạm dừng.
  paused,

  /// Đang mở bài hoặc đang chờ thêm dữ liệu.
  loading,
  playing,

  /// Mất mạng. Vị trí được giữ, tự phát tiếp khi có mạng.
  waiting,
}

/// Hẹn giờ tắt: tới [endsAt], hoặc hết bài đang phát khi [endsAt] là null.
class SleepTimer {
  const SleepTimer.at(DateTime this.endsAt);
  const SleepTimer.endOfSong() : endsAt = null;

  final DateTime? endsAt;
}

class PlaybackState {
  const PlaybackState({
    this.queue = const PlayQueue.empty(),
    this.phase = PlayPhase.paused,
    this.speed = 1,
    this.sleepTimer,
  });

  final PlayQueue queue;
  final PlayPhase phase;
  final double speed;
  final SleepTimer? sleepTimer;

  Track? get track => queue.current;

  /// Người dùng muốn nghe, dù nhạc có thể đang chờ tải hoặc chờ mạng.
  bool get isActive => phase != PlayPhase.paused;

  /// Đã bấm phát nhưng chưa ra tiếng.
  bool get isBusy => phase == PlayPhase.loading || phase == PlayPhase.waiting;

  PlaybackState copyWith({
    PlayQueue? queue,
    PlayPhase? phase,
    double? speed,
    SleepTimer? Function()? sleepTimer,
  }) => PlaybackState(
    queue: queue ?? this.queue,
    phase: phase ?? this.phase,
    speed: speed ?? this.speed,
    sleepTimer: sleepTimer == null ? this.sleepTimer : sleepTimer(),
  );
}

class PlaybackPosition {
  const PlaybackPosition({
    this.position = Duration.zero,
    this.buffered = Duration.zero,
    this.duration = Duration.zero,
  });

  final Duration position;
  final Duration buffered;
  final Duration duration;

  @override
  bool operator ==(Object other) =>
      other is PlaybackPosition &&
      other.position == position &&
      other.buffered == buffered &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(position, buffered, duration);
}

sealed class PlaybackNotice {
  const PlaybackNotice();
}

/// Bài hỏng, đã chuyển sang bài kế.
class TrackSkipped extends PlaybackNotice {
  const TrackSkipped(this.track);

  final Track track;
}

/// Gặp bài DSD nằm trong máy. Chỉ báo một lần cho cả đoạn bài DSD liền nhau.
class DsdSkipped extends PlaybackNotice {
  const DsdSkipped();
}

/// Dừng hẳn vì nhiều bài liên tiếp không phát được.
class PlaybackGaveUp extends PlaybackNotice {
  const PlaybackGaveUp();
}
