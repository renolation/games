enum EnemyType {
  // Quái chung cả 5 bản đồ (tên hiển thị: Ốc Bươu, Muỗi, Trâu Điên).
  slime,
  bat,
  giant,
  // Quái riêng của bản đồ 2–5. Chưa có hình riêng nên tạm mượn hình quái chung
  // qua [spriteType]; hình thật thay ở mốc hình ảnh.
  durianBomb(giant),
  crazyBike(giant),
  poisonJelly(bat),
  willOWisp(slime);

  const EnemyType([this._spriteType]);

  final EnemyType? _spriteType;

  /// Loại quái cấp hình để dùng. Quái chung dùng hình của chính nó.
  EnemyType get spriteType => _spriteType ?? this;

  String get idleAsset => 'assets/enemies/${spriteType.name}_idle.png';
  String get shootAsset => 'assets/enemies/${spriteType.name}_shoot.png';
  String get hurtAsset => 'assets/enemies/${spriteType.name}_hurt.png';
  String get projectileAsset =>
      'assets/enemies/${spriteType.name}_projectile.png';
}

/// Đòn bắn xa của một loại quái.
class EnemyAttack {
  const EnemyAttack({
    required this.damage,
    required this.interval,
    required this.range,
    required this.speed,
    required this.radius,
  });

  final int damage;
  final double interval;
  final double range;
  final double speed;
  final double radius;
}

class EnemyStats {
  const EnemyStats({
    required this.hp,
    required this.speed,
    required this.damage,
    required this.radius,
    required this.gems,
    required this.imageWidth,
    required this.attack,
  });

  final double hp;
  final double speed;
  final int damage;
  final double radius;

  /// Số ngọc rơi ra khi bị hạ.
  final int gems;

  /// Bề ngang ảnh. Rộng hơn hitbox vì ảnh có lề, cánh và sừng.
  final double imageWidth;
  final EnemyAttack attack;
}
