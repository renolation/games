import '../entities/play_queue.dart';

class SavedPlayback {
  const SavedPlayback({required this.queue, required this.position});

  final PlayQueue queue;
  final Duration position;
}

abstract interface class PlaybackRepository {
  Future<SavedPlayback?> load();
  void saveQueue(PlayQueue queue);
  void savePosition(Duration position);
}
