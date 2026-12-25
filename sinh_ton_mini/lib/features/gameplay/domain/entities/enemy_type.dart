enum EnemyType {
  // Quái chung cả 5 bản đồ (tên hiển thị: Ốc Bươu, Muỗi, Trâu Điên).
  slime('slime'),
  bat('bat'),
  giant('giant'),
  // Quái riêng của bản đồ 2–5. [assetName] khớp tên file hình.
  durianBomb('durian'),
  crazyBike('motorbike'),
  poisonJelly('jellyfish'),
  willOWisp('wisp');

  const EnemyType(this.assetName);

  /// Tên dùng cho đường dẫn hình, có thể khác tên enum.
  final String assetName;

  String get idleAsset => 'assets/enemies/${assetName}_idle.png';
  String get shootAsset => 'assets/enemies/${assetName}_shoot.png';
  String get hurtAsset => 'assets/enemies/${assetName}_hurt.png';
  String get projectileAsset => 'assets/enemies/${assetName}_projectile.png';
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
