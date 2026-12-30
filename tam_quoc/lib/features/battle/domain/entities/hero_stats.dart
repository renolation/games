class HeroStats {
  const HeroStats({
    required this.health,
    required this.attack,
    required this.defense,
    required this.speed,
  });

  static const zero = HeroStats(health: 0, attack: 0, defense: 0, speed: 0);

  /// Một điểm máu đáng bao nhiêu lực chiến.
  static const healthPower = 0.5;

  final int health;
  final int attack;
  final int defense;
  final int speed;

  HeroStats operator +(HeroStats other) => HeroStats(
    health: health + other.health,
    attack: attack + other.attack,
    defense: defense + other.defense,
    speed: speed + other.speed,
  );

  /// Lực chiến, làm tròn hàng chục.
  int get power =>
      ((attack * 4 + health * healthPower + defense * 4) / 10).round() * 10;
}
