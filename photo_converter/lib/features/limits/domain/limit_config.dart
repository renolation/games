/// Numbers of the points system, in one place.
abstract final class LimitConfig {
  /// Batches up to this size are free and cost no points.
  static const freeBatchSize = 5;
  static const pointsPerPhoto = 1;
  static const pointsPerAd = 1;

  /// Given once, when the app is used for the first time.
  static const welcomePoints = 10;
}
