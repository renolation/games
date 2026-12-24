import 'package:flame/components.dart';

import '../../../domain/entities/enemy_type.dart';
import '../components/enemy_projectile.dart';

/// Giữ đạn của quái đang bay và giới hạn số lượng trên sân.
class EnemyFire {
  EnemyFire(this._world, {required this._limit});

  final World _world;
  final int _limit;
  late final _pool = ComponentPool<EnemyProjectile>(
    factory: EnemyProjectile.new,
    maxSize: _limit,
  );

  /// Component chỉ rời cây ở frame sau, nên đếm bằng danh sách riêng.
  final List<EnemyProjectile> projectiles = [];

  bool get hasRoom => projectiles.length < _limit;

  void shoot(
    EnemyType type,
    EnemyAttack attack, {
    required double damage,
    required Vector2 from,
    required Vector2 target,
  }) {
    if (!hasRoom) return;
    final projectile = _pool.acquire()
      ..owner = this
      ..fire(type, attack, damage: damage, from: from, target: target);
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
