import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/combat_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_card.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/tier_odds.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/upgrade_cards_roller.dart';

void main() {
  final fresh = CombatStats();
  List<UpgradeCard> roll(int seed, {int level = 1, CombatStats? stats}) =>
      rollUpgradeCards(Random(seed), level: level, stats: stats ?? fresh);

  test('every odds row adds up to 100%', () {
    for (final row in [...Balance.upgradeTierOdds, ...Balance.shopTierOdds]) {
      expect(row.percents, hasLength(Tier.values.length));
      expect(row.percents.reduce((a, b) => a + b), 100);
    }
  });

  test('odds rows switch at the documented levels and waves', () {
    List<int> starts(TierOdds Function(int) rowAt, int last) => [
      for (var n = 1; n <= last; n++)
        if (n == 1 || rowAt(n) != rowAt(n - 1)) n,
    ];
    expect(starts(TierOdds.forLevel, 40), [1, 4, 7, 11, 16]);
    expect(starts(TierOdds.forClearedWave, 9), [1, 3, 5, 8]);
  });

  test('rolled tiers follow the odds', () {
    final random = Random(1);
    final odds = TierOdds.forLevel(16);
    final counts = List.filled(Tier.values.length, 0);
    for (var i = 0; i < 20000; i++) {
      counts[odds.roll(random).index]++;
    }
    for (final tier in Tier.values) {
      expect(counts[tier.index] / 200, closeTo(odds.percents[tier.index], 1.5));
    }
  });

  test('offers four different stats and eventually all twelve', () {
    final seen = <StatType>{};
    for (var seed = 0; seed < 200; seed++) {
      final stats = {for (final card in roll(seed)) card.stat};
      expect(stats, hasLength(4));
      seen.addAll(stats);
    }
    expect(seen, StatType.values.toSet());
  });

  test('capped stats are not offered', () {
    final capped = CombatStats(totals: Balance.statLimits);
    for (var seed = 0; seed < 200; seed++) {
      for (final card in roll(seed, stats: capped)) {
        expect(Balance.statLimits, isNot(contains(card.stat)));
      }
    }
  });

  test('levels 5, 10, 15 and 20 always have a card of tier two or more', () {
    bool allTierOne(int level, int seed) =>
        roll(seed, level: level).every((card) => card.tier == Tier.one);
    for (final level in [5, 10, 15, 20]) {
      for (var seed = 0; seed < 300; seed++) {
        expect(allTierOne(level, seed), isFalse);
      }
    }
    expect([
      for (var seed = 0; seed < 300; seed++) allTierOne(6, seed),
    ], contains(true));
  });
}
