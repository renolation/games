import '../../../../core/entities/bounty.dart';
import '../../../../core/entities/reward.dart';
import '../../../battle/domain/entities/battle_rules.dart';

/// Một con trùm và cách đánh riêng của nó.
class DailyBoss {
  const DailyBoss({
    required this.heroId,
    required this.shortName,
    required this.ruleName,
    required this.ruleText,
    required this.hint,
    required this.attack,
    required this.par,
    required this.rules,
    this.minions = const [],
  });

  final String heroId;
  final String shortName;
  final String ruleName;
  final String ruleText;

  /// Bản ngắn của luật, vừa một dòng trong trận.
  final String hint;

  /// Công của trùm so với công trung bình của năm tướng mạnh nhất.
  final double attack;

  /// Sát thương mà đội xếp bừa thường đạt, so với lực chiến. Các mốc tính theo
  /// số này để trùm nào cũng khó như nhau.
  final double par;
  final BattleRules rules;
  final List<String> minions;
}

class BossTier {
  const BossTier({required this.ratio, required this.bounty});

  /// Sát thương cần có, so với mức thường đạt của trùm đó.
  final double ratio;
  final Bounty bounty;
}

class DailyBossRules {
  const DailyBossRules({
    required this.turns,
    required this.health,
    required this.bosses,
    required this.tiers,
  });

  /// Số lượt tính điểm mỗi ngày; đánh nháp thì không giới hạn.
  final int turns;

  /// Máu của trùm so với lực chiến của năm tướng mạnh nhất.
  final double health;

  /// Theo thứ, bắt đầu từ thứ Hai.
  final List<DailyBoss> bosses;
  final List<BossTier> tiers;

  int damageFor(DailyBoss boss, int tier, int power) =>
      (tiers[tier - 1].ratio * boss.par * power / 100).ceil() * 100;

  /// Mốc cao nhất đạt được, 0 là chưa tới mốc nào.
  int tierFor(DailyBoss boss, int damage, int power) {
    var tier = 0;
    while (tier < tiers.length && damage >= damageFor(boss, tier + 1, power)) {
      tier++;
    }
    return tier;
  }
}

/// Phần được giữ lại qua ngày.
class DailyBossLog {
  const DailyBossLog({this.records = const {}, this.openerId});

  /// Sát thương cao nhất từ trước tới giờ, theo mã trùm.
  final Map<String, int> records;

  /// Tướng được chọn mở màn; null thì lấy người mạnh nhất đội.
  final String? openerId;

  DailyBossLog copyWith({Map<String, int>? records, String? openerId}) =>
      DailyBossLog(
        records: records ?? this.records,
        openerId: openerId ?? this.openerId,
      );
}

/// Kết quả một trận để màn hình báo lại.
class DailyBossResult {
  const DailyBossResult({
    required this.boss,
    required this.damage,
    required this.previousBest,
    required this.shares,
    required this.isPractice,
    required this.tierBefore,
    required this.tier,
    required this.reward,
    this.missing,
  });

  final DailyBoss boss;
  final int damage;
  final int previousBest;

  /// Tướng và phần trăm sát thương, nhiều nhất đứng đầu.
  final List<(String heroId, int percent)> shares;
  final bool isPractice;
  final int tierBefore;
  final int tier;
  final Reward reward;

  /// Còn thiếu chừng này để lên mốc kế; null khi đã ở mốc cao nhất.
  final int? missing;

  bool get isRecord => !isPractice && damage > previousBest;
}
