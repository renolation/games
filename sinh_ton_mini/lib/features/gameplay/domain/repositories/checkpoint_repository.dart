import '../entities/checkpoint.dart';

/// Lưu và đọc ván Phiêu lưu đang dở. Chỉ giữ một ván: lưu màn mới ghi đè màn cũ.
abstract interface class CheckpointRepository {
  /// Ván đang dở, hoặc null khi không có (chưa qua màn nào, hoặc đã kết thúc).
  Checkpoint? get current;

  void save(Checkpoint checkpoint);

  void clear();
}
