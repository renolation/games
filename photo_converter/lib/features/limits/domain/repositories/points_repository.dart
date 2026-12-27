abstract interface class PointsRepository {
  /// Null before the welcome points were given.
  int? read();
  Future<void> write(int points);
}
