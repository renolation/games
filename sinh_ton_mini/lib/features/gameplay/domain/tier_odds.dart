import 'dart:math';

import 'balance.dart';
import 'entities/tier.dart';

/// Tỉ lệ bốn bậc, áp dụng từ [from] (cấp hoặc đợt) cho tới dòng kế tiếp.
class TierOdds {
  const TierOdds(this.from, this.percents);

  final int from;

  /// Phần trăm của Bậc I đến IV, cộng lại đúng 100.
  final List<int> percents;

  static TierOdds forLevel(int level) =>
      _rowFor(Balance.upgradeTierOdds, level);

  static TierOdds forClearedWave(int wave) =>
      _rowFor(Balance.shopTierOdds, wave);

  static TierOdds _rowFor(List<TierOdds> table, int value) =>
      table.lastWhere((row) => value >= row.from);

  Tier roll(Random random) {
    var ticket = random.nextInt(100);
    for (final tier in Tier.values) {
      ticket -= percents[tier.index];
      if (ticket < 0) return tier;
    }
    return Tier.values.last;
  }
}
