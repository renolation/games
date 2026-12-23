import 'dart:math';

import 'permanent_upgrade.dart';

/// Những gì người chơi giữ lại giữa các ván.
class PlayerProgress {
  const PlayerProgress({
    this.bestScore = 0,
    this.coins = 0,
    this.hpLevel = 0,
    this.damageLevel = 0,
    this.completedRuns = 0,
  });

  final int bestScore;
  final int coins;
  final int hpLevel;
  final int damageLevel;

  /// Số ván chơi tới khi thắng hoặc thua; "Bỏ ván" không tính.
  final int completedRuns;

  int levelOf(PermanentUpgradeType type) => switch (type) {
    PermanentUpgradeType.hp => hpLevel,
    PermanentUpgradeType.damage => damageLevel,
  };

  bool canBuy(PermanentUpgradeType type) {
    final cost = permanentUpgradeCost(levelOf(type));
    return cost != null && coins >= cost;
  }

  /// Trả về chính nó khi không đủ xu hoặc đã đầy cấp.
  PlayerProgress buy(PermanentUpgradeType type) {
    final cost = permanentUpgradeCost(levelOf(type));
    if (cost == null || coins < cost) return this;
    return _copyWith(
      coins: coins - cost,
      hpLevel: type == PermanentUpgradeType.hp ? hpLevel + 1 : null,
      damageLevel: type == PermanentUpgradeType.damage ? damageLevel + 1 : null,
    );
  }

  PlayerProgress addCoins(int amount) => _copyWith(coins: coins + amount);

  PlayerProgress withFinishedRun({
    required int score,
    required int coins,
    required bool completed,
  }) => _copyWith(
    bestScore: max(bestScore, score),
    coins: this.coins + coins,
    completedRuns: completed ? completedRuns + 1 : null,
  );

  PlayerProgress _copyWith({
    int? bestScore,
    int? coins,
    int? hpLevel,
    int? damageLevel,
    int? completedRuns,
  }) => PlayerProgress(
    bestScore: bestScore ?? this.bestScore,
    coins: coins ?? this.coins,
    hpLevel: hpLevel ?? this.hpLevel,
    damageLevel: damageLevel ?? this.damageLevel,
    completedRuns: completedRuns ?? this.completedRuns,
  );

  Object get _values => (bestScore, coins, hpLevel, damageLevel, completedRuns);

  @override
  bool operator ==(Object other) =>
      other is PlayerProgress && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
