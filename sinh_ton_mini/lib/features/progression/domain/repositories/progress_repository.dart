import '../entities/player_progress.dart';

abstract interface class ProgressRepository {
  PlayerProgress get current;

  /// Phát giá trị mới sau mỗi lần [save].
  Stream<PlayerProgress> get changes;

  void save(PlayerProgress progress);
}
