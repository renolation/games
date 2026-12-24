import 'dart:math';

import 'balance.dart';
import 'entities/combat_stats.dart';
import 'entities/stat_type.dart';
import 'entities/tier.dart';
import 'entities/upgrade_card.dart';
import 'tier_odds.dart';

/// Các thẻ cho lượt chọn của [level]: khác loại nhau, bỏ loại đã chạm giới hạn.
/// Đổi lựa chọn bằng video cũng gọi hàm này với cùng [level].
List<UpgradeCard> rollUpgradeCards(
  Random random, {
  required int level,
  required CombatStats stats,
}) {
  final open = [
    for (final stat in StatType.values)
      if (!stats.isCapped(stat)) stat,
  ]..shuffle(random);
  final odds = TierOdds.forLevel(level);
  final cards = [
    for (final stat in open.take(Balance.upgradeCardCount))
      UpgradeCard(stat, odds.roll(random)),
  ];
  if (Balance.guaranteedTierLevels.contains(level) &&
      cards.every((card) => card.tier == Tier.one)) {
    final lucky = random.nextInt(cards.length);
    cards[lucky] = UpgradeCard(cards[lucky].stat, Tier.two);
  }
  return List.unmodifiable(cards);
}
