import 'dart:ui';

import 'package:flame/cache.dart';

import '../../domain/entities/enemy_type.dart';

/// Ảnh của một loại quái, mọi con cùng loại dùng chung.
class EnemyImages {
  const EnemyImages._(this.idle, this.shoot, this.hurt, this.projectile);

  final Image idle;
  final Image shoot;
  final Image hurt;
  final Image projectile;

  static Future<Map<EnemyType, EnemyImages>> loadAll(Images cache) async => {
    for (final type in EnemyType.values)
      type: EnemyImages._(
        await cache.load(type.idleAsset),
        await cache.load(type.shootAsset),
        await cache.load(type.hurtAsset),
        await cache.load(type.projectileAsset),
      ),
  };
}
