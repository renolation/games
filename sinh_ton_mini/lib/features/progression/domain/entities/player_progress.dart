import 'dart:math';

import 'adventure_progress.dart';
import 'permanent_upgrade.dart';
import 'player_level.dart';
import 'skin.dart';

/// Những gì người chơi giữ lại giữa các ván.
class PlayerProgress {
  const PlayerProgress({
    this.bestScore = 0,
    this.coins = 0,
    this.hpLevel = 0,
    this.damageLevel = 0,
    this.completedRuns = 0,
    this.totalXp = 0,
    this.skin = Skin.chicken,
    this.unlockedMaps = 1,
  });

  final int bestScore;
  final int coins;
  final int hpLevel;
  final int damageLevel;

  /// Số ván chơi tới khi thắng hoặc thua; "Bỏ ván" không tính.
  final int completedRuns;

  /// Tổng XP người chơi từ trước tới nay.
  final int totalXp;

  /// Skin đang dùng.
  final Skin skin;

  /// Số bản đồ Phiêu lưu đã mở, luôn ít nhất 1.
  final int unlockedMaps;

  PlayerLevel get playerLevel => PlayerLevel.fromTotalXp(totalXp);

  /// Tiến trình mở khoá bản đồ Phiêu lưu.
  AdventureProgress get adventure =>
      AdventureProgress(unlockedMaps: unlockedMaps);

  /// Mở bản đồ kế sau khi hạ trùm bản đồ [index]. Trả về chính nó khi bản đồ
  /// kế đã mở từ trước.
  PlayerProgress clearedMap(int index) =>
      _copyWith(unlockedMaps: adventure.clearedMap(index).unlockedMaps);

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

  /// Trả về chính nó khi [skin] còn khóa.
  PlayerProgress useSkin(Skin skin) =>
      skin.isUnlockedAt(playerLevel.level) ? _copyWith(skin: skin) : this;

  PlayerProgress addCoins(int amount) => _copyWith(coins: coins + amount);

  /// XP người chơi nhận được bằng đúng điểm của ván.
  PlayerProgress withFinishedRun({
    required int score,
    required int coins,
    required bool completed,
  }) => _copyWith(
    bestScore: max(bestScore, score),
    coins: this.coins + coins,
    completedRuns: completed ? completedRuns + 1 : null,
    totalXp: totalXp + score,
  );

  PlayerProgress _copyWith({
    int? bestScore,
    int? coins,
    int? hpLevel,
    int? damageLevel,
    int? completedRuns,
    int? totalXp,
    Skin? skin,
    int? unlockedMaps,
  }) => PlayerProgress(
    bestScore: bestScore ?? this.bestScore,
    coins: coins ?? this.coins,
    hpLevel: hpLevel ?? this.hpLevel,
    damageLevel: damageLevel ?? this.damageLevel,
    completedRuns: completedRuns ?? this.completedRuns,
    totalXp: totalXp ?? this.totalXp,
    skin: skin ?? this.skin,
    unlockedMaps: unlockedMaps ?? this.unlockedMaps,
  );

  Object get _values => (
    bestScore,
    coins,
    hpLevel,
    damageLevel,
    completedRuns,
    totalXp,
    skin,
    unlockedMaps,
  );

  @override
  bool operator ==(Object other) =>
      other is PlayerProgress && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
