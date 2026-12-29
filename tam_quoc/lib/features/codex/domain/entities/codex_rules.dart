import '../../../../core/entities/hero_traits.dart';
import '../../../battle/domain/entities/stat_boost.dart';

/// Một nhóm tướng có duyên: có đủ cả nhóm thì được cộng chỉ số.
class HeroBond {
  const HeroBond({
    required this.id,
    required this.name,
    required this.heroIds,
    required this.stat,
    this.role,
  });

  final String id;
  final String name;
  final List<String> heroIds;
  final BoostStat stat;

  /// Vai được cộng; null là cả đội.
  final HeroRole? role;
}

/// Số liệu của Đồ Giám.
class CodexRules {
  const CodexRules({
    required this.gifts,
    required this.stories,
    required this.bonds,
    required this.bondPercents,
    required this.bondStars,
    required this.milestones,
    required this.milestonePercent,
    required this.factionStats,
    required this.cap,
  });

  /// Ngọc cho lần đầu gặp, theo bậc.
  final Map<Rarity, int> gifts;
  final Map<String, String> stories;
  final List<HeroBond> bonds;

  /// Phần trăm được cộng và số sao cả nhóm cần có, theo cấp duyên.
  final List<int> bondPercents;
  final List<int> bondStars;

  /// Số tướng một phe cần có ở từng mốc; mốc cuối luôn là đủ cả phe.
  final List<int> milestones;
  final int milestonePercent;
  final Map<Faction, BoostStat> factionStats;

  /// Tổng mỗi chỉ số không vượt quá số này.
  final int cap;

  int get maxBondLevel => bondPercents.length;
}
