import '../entities/dailies_state.dart';

abstract interface class DailiesRepository {
  DailiesState get current;

  /// Phát giá trị mới sau mỗi lần [save].
  Stream<DailiesState> get changes;

  void save(DailiesState state);
}
