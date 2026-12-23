import 'dart:math';

import 'balance.dart';
import 'entities/enemy_type.dart';

/// Quyết định khi nào sinh địch và sinh loại nào.
class SpawnSchedule {
  SpawnSchedule(this._random);

  final Random _random;
  double _untilNext = 0;

  void reset() => _untilNext = 0;

  /// Khoảng cách giữa hai lần sinh, giảm đều trong suốt ván.
  static double intervalAt(double elapsed) {
    final progress = (elapsed / Balance.runSeconds).clamp(0.0, 1.0);
    return Balance.spawnIntervalStart +
        (Balance.spawnIntervalEnd - Balance.spawnIntervalStart) * progress;
  }

  static List<EnemyType> typesAt(double elapsed) => [
    for (final MapEntry(key: type, value: stats) in Balance.enemies.entries)
      if (elapsed >= stats.spawnsFrom) type,
  ];

  /// Trả về loại địch cần sinh trong frame này, hoặc null. Khi sân đã đầy thì
  /// lượt đó bị bỏ, không dồn lại để sinh ồ ạt lúc có chỗ trống.
  EnemyType? update(double dt, {required double elapsed, required int alive}) {
    _untilNext -= dt;
    if (_untilNext > 0) return null;
    _untilNext = intervalAt(elapsed);
    if (alive >= Balance.maxEnemies) return null;
    final types = typesAt(elapsed);
    return types[_random.nextInt(types.length)];
  }
}
