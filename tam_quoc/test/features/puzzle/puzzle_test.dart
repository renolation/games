import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle_hint.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle_log.dart';
import 'package:tam_quoc/features/puzzle/domain/entities/puzzle_plan.dart';
import 'package:tam_quoc/features/puzzle/domain/services/puzzle_solver.dart';
import 'package:tam_quoc/features/puzzle/puzzle_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late PuzzleRules rules;

  setUp(() async {
    rootBundle.clear();
    game = ProviderContainer(overrides: await testOverrides());
    addTearDown(game.dispose);
    clearStages(game, 19);
    rules = game.read(puzzleRulesProvider);
  });

  PuzzleOutcome play(int index, PuzzlePlan plan) {
    final mission = game.read(puzzleControllerProvider).mission(index, plan);
    final BattleOutcome outcome = mission.settle(
      BattleEngine.run(
        allies: mission.ally.members,
        enemies: mission.enemy.members,
        seed: mission.seed!,
        rules: mission.rules,
      ),
    );
    return outcome.reportArgument! as PuzzleOutcome;
  }

  PuzzlePlan planFor(int index, bool Function(PuzzleResult) accepts) {
    final heroes = game.read(heroesProvider);
    final puzzle = rules.puzzles[index];
    return PuzzleSolver.plansOf(puzzle).firstWhere(
      (plan) => accepts(
        PuzzleSolver.judge(puzzle, PuzzleSolver.play(puzzle, plan, heroes)),
      ),
    );
  }

  test('sáu quyển, mỗi quyển mười thế, tên và đội không trùng', () {
    expect(rules.books, hasLength(6));
    expect(
      [for (final it in rules.books) it.puzzles.length],
      [
        ...[10, 10, 10, 10, 10, 10],
      ],
    );
    expect({for (final it in rules.puzzles) it.name}, hasLength(60));
    expect({
      for (final it in rules.puzzles) ([...it.heroIds]..sort()).join(),
    }, hasLength(60));
    expect([rules.bookOf(0), rules.bookOf(9), rules.bookOf(10)], [0, 0, 1]);
    expect(rules.milestones.last.stars, rules.starTotal);
  });

  // Đánh thử mọi cách xếp. Sửa kỹ năng tướng hay luật trận mà thế nào hỏng thì
  // test này báo tên; chạy lại `tool/build_puzzles.dart` để tạo thế mới.
  test('60 thế: đủ khó, đủ ba sao, gợi ý đúng', () {
    final heroes = game.read(heroesProvider);
    for (final (index, puzzle) in rules.puzzles.indexed) {
      var total = 0;
      var wins = 0;
      var perfect = 0;
      for (final plan in PuzzleSolver.plansOf(puzzle)) {
        total++;
        final result = PuzzleSolver.judge(
          puzzle,
          PuzzleSolver.play(puzzle, plan, heroes),
        );
        if (!result.isWin) continue;
        wins++;
        if (PuzzleSolver.starsOf(result) == 3) perfect++;
        expect(
          puzzle.hint.holds(plan, puzzle.enemies),
          isTrue,
          reason: 'gợi ý của ${puzzle.name}',
        );
      }
      expect(
        wins / total,
        inInclusiveRange(0.02, index < 3 ? 0.4 : 0.12),
        reason: puzzle.name,
      );
      expect(perfect, greaterThan(0), reason: puzzle.name);
      expect(
        PuzzleSolver.play(
          puzzle,
          PuzzleSolver.openingPlan(puzzle),
          heroes,
        ).isWin,
        isFalse,
        reason: 'chưa xếp gì đã thắng: ${puzzle.name}',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('quyển nào dạy điều nấy', () {
    final heroes = game.read(heroesProvider);
    for (final puzzle in rules.books[2].puzzles) {
      expect(
        puzzle.hint.kind,
        anyOf(PuzzleHintKind.opener, PuzzleHintKind.openerAmong),
      );
    }
    for (final puzzle in rules.books[3].puzzles) {
      final own = heroes[puzzle.hint.heroId]!.faction;
      final foe = heroes[puzzle.hint.otherId]!.faction;
      expect(
        BattleEngine.counters[own] == foe || BattleEngine.counters[foe] == own,
        isTrue,
        reason: puzzle.name,
      );
    }
  });

  test('đặt tướng theo thứ tự nào cũng ra cùng một trận', () {
    final heroes = game.read(heroesProvider);
    for (final puzzle in rules.puzzles) {
      final plan = PuzzleSolver.openingPlan(puzzle);
      final reversed = PuzzlePlan(
        Map.fromEntries(plan.slots.entries.toList().reversed),
        plan.openerId,
      );
      final first = PuzzleSolver.play(puzzle, plan, heroes);
      final second = PuzzleSolver.play(puzzle, reversed, heroes);
      expect(second.events.length, first.events.length);
      expect(second.rounds, first.rounds);
    }
  });

  test('quà chỉ phát ở lần giải đầu, sao cộng dồn', () {
    final jade = game.read(walletProvider)[GameResource.jade];
    final plan = planFor(0, (it) => it.isWin);
    expect(play(0, plan).reward.resources[GameResource.jade], 10);
    expect(play(0, plan).reward.isEmpty, isTrue);
    final perfect = planFor(0, (it) => PuzzleSolver.starsOf(it) == 3);
    expect(play(0, perfect).record.stars, 3);
    // Thua sau khi đã giải thì không mất sao.
    final loss = play(0, planFor(0, (it) => !it.isWin));
    expect([loss.record.stars, loss.record.losses], [3, 0]);
    expect(game.read(walletProvider)[GameResource.jade], jade + 10);
  });

  test('luôn có ba thế mở, thua ba lần thì mở gợi ý', () {
    PuzzleLog log() => game.read(puzzleLogProvider);
    expect(log().openIn(rules), [0, 1, 2]);
    play(1, planFor(1, (it) => it.isWin));
    expect(log().openIn(rules), [0, 2, 3]);
    expect(log().isOpen(rules, 1), isTrue);
    expect(log().isOpen(rules, 4), isFalse);
    final loss = planFor(0, (it) => !it.isWin);
    for (final left in [2, 1, 0]) {
      play(0, loss);
      expect(log().lossesToHint(rules, 0), left);
    }
    expect(log().lossesToHint(rules, 1), 0);
  });

  test('mốc sao nhận một lần', () {
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.write(
            puzzleSlice,
            PuzzleLog(
              records: {
                for (var index = 0; index < 12; index++)
                  index: const PuzzleRecord(
                    isSolved: true,
                    isFast: true,
                    isUnhurt: true,
                  ),
              },
            ),
          ),
        );
    expect(game.read(waitingPuzzleGiftsProvider), [15, 35]);
    expect(game.read(hasPuzzleNewsProvider), isTrue);
    final reward = game.read(puzzleControllerProvider).claim();
    expect(reward.resources[GameResource.jade], 100);
    expect(reward.resources[GameResource.recruitOrder], 1);
    expect(game.read(puzzleControllerProvider).claim().isEmpty, isTrue);
    expect(game.read(hasPuzzleNewsProvider), isFalse);
  });

  test('lưu rồi đọc lại giữ nguyên sao, số lần thua, mốc', () {
    const log = PuzzleLog(
      records: {
        3: PuzzleRecord(isSolved: true, isUnhurt: true, losses: 2),
        7: PuzzleRecord(losses: 5),
      },
      claimed: {15},
    );
    final again = puzzleSlice.decode(puzzleSlice.encode(log));
    expect(puzzleSlice.encode(again), puzzleSlice.encode(log));
    expect(again.stars, 2);
    expect(puzzleSlice.decode(const {}).records, isEmpty);
  });
}
