import 'dart:math';

import '../../../gameplay/domain/balance.dart';
import '../../../gameplay/domain/entities/stat_type.dart';
import 'adventure_progress.dart';
import 'permanent_upgrade.dart';
import 'player_level.dart';
import 'skin.dart';

/// Những gì người chơi giữ lại giữa các ván.
class PlayerProgress {
  const PlayerProgress({
    this.bestScore = 0,
    this.coins = 0,
    this.upgradeLevels = const {},
    this.completedRuns = 0,
    this.totalXp = 0,
    this.skin = Skin.chicken,
    this.unlockedMaps = 1,
  });

  final int bestScore;
  final int coins;

  /// Cấp của từng nâng cấp vĩnh viễn; loại vắng mặt coi như cấp 0.
  final Map<PermanentUpgradeType, int> upgradeLevels;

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

  int levelOf(PermanentUpgradeType type) => upgradeLevels[type] ?? 0;

  bool canBuy(PermanentUpgradeType type) {
    final cost = permanentUpgradeCost(type, levelOf(type));
    return cost != null && coins >= cost;
  }

  /// Trả về chính nó khi không đủ xu hoặc đã đầy cấp.
  PlayerProgress buy(PermanentUpgradeType type) {
    final cost = permanentUpgradeCost(type, levelOf(type));
    if (cost == null || coins < cost) return this;
    return _copyWith(
      coins: coins - cost,
      upgradeLevels: {...upgradeLevels, type: levelOf(type) + 1},
    );
  }

  /// Cộng chỉ số đầu ván từ các nâng cấp vĩnh viễn.
  Map<StatType, double> get permanentStatBonus => {
    StatType.maxHp:
        levelOf(PermanentUpgradeType.hp) *
        Balance.permanentHpPerLevel.toDouble(),
    StatType.damage:
        levelOf(PermanentUpgradeType.damage) *
        Balance.permanentDamagePercentPerLevel,
    StatType.moveSpeed:
        levelOf(PermanentUpgradeType.speed) *
        Balance.permanentSpeedPercentPerLevel,
    StatType.magnet:
        levelOf(PermanentUpgradeType.magnet) *
        Balance.permanentMagnetPercentPerLevel,
    StatType.armor:
        levelOf(PermanentUpgradeType.armor) *
        Balance.permanentArmorPerLevel.toDouble(),
  };

  /// Số ngọc có sẵn đầu ván từ nâng cấp "Ngọc khởi đầu".
  int get permanentStartingGems =>
      levelOf(PermanentUpgradeType.startingGems) *
      Balance.permanentStartGemsPerLevel;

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
    Map<PermanentUpgradeType, int>? upgradeLevels,
    int? completedRuns,
    int? totalXp,
    Skin? skin,
    int? unlockedMaps,
  }) => PlayerProgress(
    bestScore: bestScore ?? this.bestScore,
    coins: coins ?? this.coins,
    upgradeLevels: upgradeLevels ?? this.upgradeLevels,
    completedRuns: completedRuns ?? this.completedRuns,
    totalXp: totalXp ?? this.totalXp,
    skin: skin ?? this.skin,
    unlockedMaps: unlockedMaps ?? this.unlockedMaps,
  );

  /// Chuỗi so sánh ổn định cho cấp nâng cấp, vì Map không so sánh theo giá trị.
  String get _upgradeKey =>
      [for (final type in PermanentUpgradeType.values) levelOf(type)].join(',');

  Object get _values => (
    bestScore,
    coins,
    _upgradeKey,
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
