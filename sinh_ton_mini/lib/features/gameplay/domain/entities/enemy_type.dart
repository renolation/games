enum EnemyType { slime, bat, giant }

class EnemyStats {
  const EnemyStats({
    required this.spawnsFrom,
    required this.hp,
    required this.speed,
    required this.damage,
    required this.radius,
    required this.xp,
  });

  /// Giây thứ mấy của ván thì loại này bắt đầu xuất hiện.
  final double spawnsFrom;
  final double hp;
  final double speed;
  final int damage;
  final double radius;
  final int xp;
}
