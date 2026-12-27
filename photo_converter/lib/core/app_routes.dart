/// Names of the screens, so that a feature can open a screen of another one
/// without importing it.
abstract final class AppRoutes {
  static const home = '/';

  /// Argument: photos already selected. Result: the new selection.
  static const choosePhotos = '/choose';
  static const selected = '/selected';
  static const formats = '/formats';
  static const options = '/options';

  /// Argument: the photos of a large batch. Result: how many to convert.
  static const limit = '/limit';
  static const plans = '/plans';
  static const converting = '/converting';
  static const report = '/report';
}
