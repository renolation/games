import 'dart:math';

import 'hero_stats.dart';

enum BoostStat { attack, health, defense }

/// Phần trăm cộng thêm vào chỉ số, ngoài cấp, sao và trang bị.
class StatBoost {
  const StatBoost({this.attack = 0, this.health = 0, this.defense = 0});

  static const none = StatBoost();

  static StatBoost of(BoostStat stat, int percent) => switch (stat) {
    BoostStat.attack => StatBoost(attack: percent),
    BoostStat.health => StatBoost(health: percent),
    BoostStat.defense => StatBoost(defense: percent),
  };

  final int attack;
  final int health;
  final int defense;

  bool get isNone => attack == 0 && health == 0 && defense == 0;

  int operator [](BoostStat stat) => switch (stat) {
    BoostStat.attack => attack,
    BoostStat.health => health,
    BoostStat.defense => defense,
  };

  StatBoost operator +(StatBoost other) => StatBoost(
    attack: attack + other.attack,
    health: health + other.health,
    defense: defense + other.defense,
  );

  /// Mỗi chỉ số không quá [cap] phần trăm.
  StatBoost cappedAt(int cap) => StatBoost(
    attack: min(attack, cap),
    health: min(health, cap),
    defense: min(defense, cap),
  );

  HeroStats applyTo(HeroStats stats) => isNone
      ? stats
      : HeroStats(
          health: (stats.health * (100 + health) / 100).round(),
          attack: (stats.attack * (100 + attack) / 100).round(),
          defense: (stats.defense * (100 + defense) / 100).round(),
          speed: stats.speed,
        );

  @override
  bool operator ==(Object other) =>
      other is StatBoost &&
      other.attack == attack &&
      other.health == health &&
      other.defense == defense;

  @override
  int get hashCode => Object.hash(attack, health, defense);
}
