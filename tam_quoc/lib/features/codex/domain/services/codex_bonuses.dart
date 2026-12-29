import '../../../../core/entities/hero_traits.dart';
import '../../../battle/domain/entities/stat_boost.dart';
import '../entities/codex_rules.dart';

/// Sưu tập của một phe.
typedef FactionProgress = ({int owned, int total, int percent, int? next});

/// Tính duyên và mốc phe từ các tướng đang có.
abstract final class CodexBonuses {
  /// Cấp của một duyên: 0 khi còn thiếu người. [starsOf] trả về 0 khi chưa có
  /// tướng.
  static int bondLevel(
    CodexRules rules,
    HeroBond bond,
    int Function(String heroId) starsOf,
  ) {
    final lowest = bond.heroIds.map(starsOf).reduce((a, b) => a < b ? a : b);
    return rules.bondStars.where((stars) => lowest >= stars).length;
  }

  static FactionProgress factionProgress(
    CodexRules rules, {
    required int owned,
    required int total,
  }) {
    final marks = [...rules.milestones.where((count) => count < total), total];
    return (
      owned: owned,
      total: total,
      percent:
          marks.where((count) => owned >= count).length *
          rules.milestonePercent,
      next: marks.where((count) => count > owned).firstOrNull,
    );
  }

  /// Tổng cộng cho tướng vai [role]; null là phần cả đội cùng được.
  static StatBoost total(
    CodexRules rules, {
    required Map<String, int> bondLevels,
    required Map<Faction, FactionProgress> factions,
    HeroRole? role,
  }) {
    var sum = StatBoost.none;
    for (final bond in rules.bonds) {
      final level = bondLevels[bond.id] ?? 0;
      if (level == 0 || (bond.role != null && bond.role != role)) continue;
      sum += StatBoost.of(bond.stat, rules.bondPercents[level - 1]);
    }
    for (final MapEntry(key: faction, value: progress) in factions.entries) {
      sum += StatBoost.of(rules.factionStats[faction]!, progress.percent);
    }
    return sum.cappedAt(rules.cap);
  }
}
