enum EnemyType {
  slime,
  bat,
  giant;

  String get idleAsset => 'assets/enemies/${name}_idle.png';
  String get shootAsset => 'assets/enemies/${name}_shoot.png';
  String get hurtAsset => 'assets/enemies/${name}_hurt.png';
  String get projectileAsset => 'assets/enemies/${name}_projectile.png';
}

/// Đòn bắn xa của một loại quái.
class EnemyAttack {
  const EnemyAttack({
    required this.damage,
    required this.interval,
    required this.range,
    required this.speed,
    required this.radius,
    this.startsFrom = 0,
  });

  /// Trước giây này của ván thì loại quái chưa biết bắn.
  final double startsFrom;
  final int damage;
  final double interval;
  final double range;
  final double speed;
  final double radius;
}

class EnemyStats {
  const EnemyStats({
    required this.spawnsFrom,
    required this.hp,
    required this.speed,
    required this.damage,
    required this.radius,
    required this.xp,
    required this.imageWidth,
    required this.attack,
  });

  /// Giây thứ mấy của ván thì loại này bắt đầu xuất hiện.
  final double spawnsFrom;
  final double hp;
  final double speed;
  final int damage;
  final double radius;
  final int xp;

  /// Bề ngang ảnh. Rộng hơn hitbox vì ảnh có lề, cánh và sừng.
  final double imageWidth;
  final EnemyAttack attack;
}
