import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/day_change.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/arena/arena_di.dart';
import 'package:tam_quoc/features/arena/domain/entities/arena.dart';
import 'package:tam_quoc/features/arena/domain/services/arena_rivals.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 10, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
        randomProvider.overrideWithValue(GameRandom(7)),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 15);
    game.read(arenaControllerProvider).enter();
  });

  ArenaSeason season() => game.read(arenaSeasonProvider)!;
  ArenaRivals rivals() => game.read(arenaRivalsProvider);
  void fight(int rank, {required bool isWin}) => game
      .read(arenaControllerProvider)
      .missionAgainst(season().seatAt(rank))!
      .settle(
        BattleReport(
          isWin: isWin,
          rounds: 1,
          events: const [],
          units: const [],
        ),
      );
  void nextDay(int days) {
    now = now.add(Duration(days: days));
    game.invalidate(todayProvider);
    game.read(dayChangeProvider)();
  }

  test('vào lần đầu thì đứng cuối, có sẵn đội như đội đánh ải', () {
    expect(season().rank, 50);
    expect(
      game.read(squadProvider(LineupKind.arena)).power,
      game.read(squadProvider(LineupKind.campaign)).power,
    );
  });

  test('thắng người trên thì đổi chỗ, thắng người dưới hay thua thì không', () {
    fight(40, isWin: true);
    expect(season().rank, 40);
    fight(45, isWin: true);
    expect(season().rank, 40);
    fight(35, isWin: false);
    expect(season().rank, 40);
    expect(season().board.toSet(), hasLength(50));
    // Trận đầu miễn phí nên mới mất 2 trong 5 lượt.
    expect(game.read(arenaTurnsProvider), 3);
  });

  test('hết lượt thì không đấu được, sang ngày thì đủ lại', () {
    for (var i = 0; i < 6; i++) {
      fight(49, isWin: false);
    }
    expect(game.read(arenaTurnsProvider), 0);
    expect(
      game.read(arenaControllerProvider).missionAgainst(season().seatAt(49)),
      isNull,
    );
    nextDay(1);
    expect(game.read(arenaTurnsProvider), 5);
  });

  test('đủ 7 ngày thì gửi thưởng theo hạng rồi mở mùa mới', () {
    fight(8, isWin: true);
    nextDay(6);
    expect(
      (
        season().rank,
        season().daysLeft(
          game.read(todayProvider),
          game.read(arenaRulesProvider),
        ),
      ),
      (8, 1),
    );
    nextDay(1);
    expect(season().rank, 50);
    final mail = game.read(mailboxProvider).mails.single;
    expect(
      mail.reward.toJson(),
      game.read(arenaRulesProvider).prizeFor(8).toJson(),
    );
    // Mùa không đấu trận nào thì không có thưởng.
    nextDay(7);
    expect(game.read(mailboxProvider).mails, hasLength(1));
  });

  test('ba đối thủ khác nhau, không có mình, ở mọi hạng', () {
    for (var rank = 1; rank <= 50; rank++) {
      final board = [for (var seat = 1; seat < 50; seat++) seat]
        ..insert(rank - 1, ArenaSeason.player);
      for (var shuffles = 0; shuffles < 5; shuffles++) {
        final picked = rivals().ranksFor(
          ArenaSeason(
            start: season().start,
            seed: 5,
            power: 1000,
            level: 10,
            board: board,
            shuffles: shuffles,
          ),
        );
        expect(picked.toSet(), hasLength(3), reason: 'hạng $rank');
        expect(picked, isNot(contains(rank)));
        expect(picked.every((other) => other >= 1 && other <= 50), isTrue);
      }
    }
  });

  test('đối thủ dựng lại y hệt, lực chiến giảm dần theo hạng', () {
    int powerAt(int rank) =>
        rivals().build(season(), season().seatAt(rank)).power;
    expect(powerAt(10), powerAt(10));
    final mine = season().power;
    expect(powerAt(1) / mine, closeTo(1.4, 0.03));
    expect(powerAt(49) / mine, closeTo(0.65, 0.03));
    final names = {
      for (var rank = 1; rank < 50; rank++)
        rivals().build(season(), season().seatAt(rank)).name,
    };
    expect(names, hasLength(49));
  });

  test('cuối bảng dễ thắng, đầu bảng khó', () {
    final allies = game
        .read(squadProvider(LineupKind.arena))
        .sideNamed('')
        .members;
    double winRate(int rank) {
      final enemies = rivals().build(season(), season().seatAt(rank)).members;
      var wins = 0;
      for (var seed = 1; seed <= 60; seed++) {
        if (BattleEngine.run(
          allies: allies,
          enemies: enemies,
          seed: seed,
        ).isWin) {
          wins++;
        }
      }
      return wins / 60;
    }

    double average(Iterable<int> ranks) =>
        ranks.map(winRate).reduce((a, b) => a + b) / ranks.length;
    final low = average([for (var rank = 40; rank < 50; rank++) rank]);
    final top = average([for (var rank = 1; rank <= 10; rank++) rank]);
    printOnFailure('cuối bảng $low, đầu bảng $top');
    expect(low, greaterThan(0.8));
    expect(top, lessThan(0.5));
  });
}
