import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/services/hero_growth.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../../support/fakes.dart';
import '../../support/pass_traveller.dart';
import '../../support/town.dart';

/// Một người chơi vừa sức đi nhiều chuyến: quan 1 gần như chắc qua, quan 3 khó.
///
/// Xem bảng số: `--dart-define=SHOW=true`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const shows = bool.fromEnvironment('SHOW');
  const trips = int.fromEnvironment('TRIPS', defaultValue: 40);

  /// Số chặng qua được của từng chuyến.
  Future<List<int>> travel({required int count, required int level}) async {
    rootBundle.clear();
    final steps = <int>[];
    for (var luck = 1; luck <= trips; luck++) {
      final random = Random(luck);
      final game = ProviderContainer(
        overrides: [
          ...await testOverrides(),
          randomProvider.overrideWithValue(GameRandom(luck * 7919)),
        ],
      );
      clearStages(game, 30);
      final all =
          game
              .read(heroesProvider)
              .values
              .where((it) => it.rarity != Rarity.n)
              .toList()
            ..shuffle(random);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.write(
              rosterSlice,
              Roster({
                // Năm tướng chính cao cấp nhất, dự bị thấp dần.
                for (final (index, hero) in all.take(count).indexed)
                  hero.id: _owned(
                    max(1, level - max(0, index - 4) * 3),
                    1 + random.nextInt(2),
                  ),
              }),
            ),
          );
      steps.add(travelPass(game));
      game.dispose();
    }
    return steps;
  }

  for (final (count, level) in const [(12, 32), (20, 50), (32, 80)]) {
    test('$count tướng cấp $level: ba quan khó dần đúng mức', () async {
      final steps = await travel(count: count, level: level);
      double past(int step) =>
          steps.where((it) => it >= step).length / steps.length;
      final rates = [past(6), past(12), past(18)];
      if (shows) {
        // ignore: avoid_print
        print(
          '$count/$level: $rates, trung bình ${steps.reduce((a, b) => a + b) / steps.length}',
        );
      } else {
        expect(rates[0], greaterThanOrEqualTo(0.9), reason: '$rates');
        expect(rates[1], inInclusiveRange(0.5, 0.9), reason: '$rates');
        expect(rates[2], inInclusiveRange(0.1, 0.5), reason: '$rates');
      }
    });
  }
}

OwnedHero _owned(int level, int stars) => OwnedHero(
  level: level,
  stars: stars,
  breakthrough: HeroGrowth.breakthroughFor(level),
);
