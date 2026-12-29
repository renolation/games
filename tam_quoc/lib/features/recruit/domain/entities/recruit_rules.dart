import '../../../../core/entities/hero_traits.dart';
import '../../../../core/entities/reward.dart';

/// Tỉ lệ và các mức chắc chắn, đọc từ `assets/data/economy.json`.
class RecruitRules {
  const RecruitRules({
    required this.rates,
    required this.pity,
    required this.orderJade,
    required this.focusShare,
    required this.focusDays,
    required this.focusHeroes,
    required this.firstSingle,
    required this.firstTen,
    required this.milestoneDraws,
    required this.milestoneReward,
  });

  /// Phần trăm của từng bậc, tổng bằng 100.
  final Map<Rarity, double> rates;

  /// Số lượt chắc chắn có một SSR.
  final int pity;

  /// Giá ngọc của một lệnh khi đổi cho đủ lượt rút.
  final int orderJade;

  /// Phần trăm SSR là tướng tâm điểm, ở đài Tâm Điểm.
  final double focusShare;

  /// Mỗi tướng tâm điểm giữ chỗ bấy nhiêu ngày.
  final int focusDays;
  final List<String> focusHeroes;

  /// Tướng chắc chắn gặp ở lượt rút 1 và rút 10 đầu tiên, nếu chưa có.
  final List<String> firstSingle;
  final List<String> firstTen;

  final int milestoneDraws;
  final Reward milestoneReward;
}
