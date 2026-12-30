import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_member.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/battle_report.dart';
import '../battle/domain/services/hero_growth.dart';
import '../campaign/campaign_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/puzzle_codecs.dart' as codecs;
import 'domain/entities/puzzle.dart';
import 'domain/entities/puzzle_log.dart';
import 'domain/entities/puzzle_plan.dart';
import 'domain/services/puzzle_solver.dart';

const puzzleSlice = codecs.puzzleSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final puzzleRulesProvider = Provider<PuzzleRules>(
  (ref) => throw StateError('puzzleRulesProvider must be overridden'),
);

final puzzleLogProvider = Provider<PuzzleLog>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(puzzleSlice))),
);

/// Các mốc sao đã đạt mà chưa nhận quà.
final waitingPuzzleGiftsProvider = Provider<List<int>>((ref) {
  final log = ref.watch(puzzleLogProvider);
  return [
    for (final milestone in ref.watch(puzzleRulesProvider).milestones)
      if (log.stars >= milestone.stars &&
          !log.claimed.contains(milestone.stars))
        milestone.stars,
  ];
});

/// Có quà chờ nhận, hoặc chưa giải thế nào.
final hasPuzzleNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.puzzle)) &&
      (ref.watch(waitingPuzzleGiftsProvider).isNotEmpty ||
          ref.watch(puzzleLogProvider).records.isEmpty),
);

/// Kết quả một lần đánh, đưa sang màn kết quả.
class PuzzleOutcome {
  const PuzzleOutcome({
    required this.index,
    required this.result,
    required this.record,
    required this.reward,
  });

  final int index;
  final PuzzleResult result;

  /// Sao và số lần thua sau trận này.
  final PuzzleRecord record;
  final Reward reward;
}

final puzzleControllerProvider = Provider<PuzzleController>(
  PuzzleController.new,
);

class PuzzleController {
  PuzzleController(this._ref);

  final Ref _ref;

  BattleMission mission(int index, PuzzlePlan plan) {
    final puzzle = _ref.read(puzzleRulesProvider).puzzles[index];
    final heroes = _ref.read(heroesProvider);
    BattleSide side(String name, List<BattleMember> members) => BattleSide(
      name: name,
      power: members.fold(
        0,
        (sum, member) => sum + HeroGrowth.statsOf(member).power,
      ),
      members: members,
    );
    return BattleMission(
      title: AppStrings.puzzleTitle(index + 1, puzzle.name),
      ally: side(
        _ref.read(playerNameProvider),
        PuzzleSolver.allies(puzzle, plan, heroes),
      ),
      enemy: side(AppStrings.puzzleEnemy, PuzzleSolver.enemies(puzzle, heroes)),
      rules: PuzzleSolver.rulesOf(plan),
      seed: puzzle.seed,
      settle: (report) => BattleOutcome(
        reportRoute: AppRoutes.puzzleResult,
        reportArgument: _settle(index, report),
      ),
    );
  }

  PuzzleOutcome _settle(int index, BattleReport report) {
    final rules = _ref.read(puzzleRulesProvider);
    final before = _ref.read(puzzleLogProvider).of(index);
    final result = PuzzleSolver.judge(rules.puzzles[index], report);
    final record = before.after(
      isWin: result.isWin,
      isFast: result.isFast,
      isUnhurt: result.isUnhurt,
    );
    final reward = record.isSolved && !before.isSolved
        ? rules.firstWin
        : Reward.none;
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(puzzleSlice, (log) => log.withRecord(index, record));
      _ref.read(activityTrackerProvider)(draft, Activity.puzzle);
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return PuzzleOutcome(
      index: index,
      result: result,
      record: record,
      reward: reward,
    );
  }

  /// Nhận quà các mốc sao đã đạt.
  Reward claim() {
    final waiting = _ref.read(waitingPuzzleGiftsProvider);
    var total = Reward.none;
    for (final milestone in _ref.read(puzzleRulesProvider).milestones) {
      if (waiting.contains(milestone.stars)) total += milestone.reward;
    }
    if (waiting.isEmpty) return total;
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(puzzleSlice, (log) => log.withClaimed(waiting));
      _ref.read(rewardGranterProvider).grant(draft, total);
    });
    return total;
  }
}
