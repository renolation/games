import 'package:flame/components.dart';

import '../../../domain/balance.dart';
import '../../../domain/entities/enemy_type.dart';
import '../components/enemy_projectile.dart';

/// Giữ đạn của quái đang bay và giới hạn số lượng trên sân.
class EnemyFire {
  EnemyFire(this._world);

  final World _world;
  final _pool = ComponentPool<EnemyProjectile>(
    factory: EnemyProjectile.new,
    maxSize: Balance.maxEnemyProjectiles,
  );

  /// Component chỉ rời cây ở frame sau, nên đếm bằng danh sách riêng.
  final List<EnemyProjectile> projectiles = [];

  bool get hasRoom => projectiles.length < Balance.maxEnemyProjectiles;

  void shoot(EnemyType type, {required Vector2 from, required Vector2 target}) {
    if (!hasRoom) return;
    final projectile = _pool.acquire()..fire(type, from, target);
    projectiles.add(projectile);
    _world.add(projectile);
  }

  void remove(EnemyProjectile projectile) {
    if (!projectiles.remove(projectile)) return;
    projectile
      ..isHarmful = false
      ..removeFromParent();
  }

  void clear() => projectiles.toList().forEach(remove);
}
