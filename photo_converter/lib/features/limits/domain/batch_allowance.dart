import 'dart:math';

import 'limit_config.dart';

/// How much of a batch may be converted now, and whether it costs points.
class BatchAllowance {
  const BatchAllowance._({
    required this.requested,
    required this.allowed,
    required this.usesPoints,
    required this.missingPoints,
  });

  factory BatchAllowance.of({
    required int photos,
    required int points,
    required bool unlimited,
  }) {
    if (unlimited || photos <= LimitConfig.freeBatchSize) {
      return BatchAllowance._(
        requested: photos,
        allowed: photos,
        usesPoints: false,
        missingPoints: 0,
      );
    }
    final affordable = points ~/ LimitConfig.pointsPerPhoto;
    final allowed = min(photos, max(LimitConfig.freeBatchSize, affordable));
    return BatchAllowance._(
      requested: photos,
      allowed: allowed,
      // The free part of a large batch is as free as a small batch.
      usesPoints: allowed > LimitConfig.freeBatchSize,
      missingPoints: max(0, photos * LimitConfig.pointsPerPhoto - points),
    );
  }

  final int requested;

  /// Photos that can be converted without another ad or a plan.
  final int allowed;

  /// Whether each converted photo takes `LimitConfig.pointsPerPhoto`.
  final bool usesPoints;
  final int missingPoints;

  bool get isComplete => allowed == requested;
}
