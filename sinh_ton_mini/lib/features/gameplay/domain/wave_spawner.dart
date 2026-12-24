import 'dart:math';

import 'balance.dart';
import 'entities/enemy_type.dart';
import 'wave.dart';

/// Quyết định khi nào sinh quái và sinh loại nào trong một đợt.
class WaveSpawner {
  WaveSpawner(this._random);

  final Random _random;
  double _untilNext = 0;

  void reset() => _untilNext = 0;

  /// Trả về loại quái cần sinh trong frame này, hoặc null. Khi sân đã đầy thì
  /// lượt đó bị bỏ, không dồn lại để sinh ồ ạt lúc có chỗ trống.
  EnemyType? update(double dt, {required Wave wave, required int alive}) {
    _untilNext -= dt;
    if (_untilNext > 0) return null;
    _untilNext = wave.spawnInterval;
    if (alive >= Balance.maxEnemies) return null;
    final types = wave.enemyTypes;
    return types[_random.nextInt(types.length)];
  }
}
