import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/battle_rules.dart';
import '../battle/domain/entities/lineup.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/entities/stage.dart';
import '../campaign/domain/services/stage_enemies.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/tower_codecs.dart' as codecs;
import 'domain/entities/tower.dart';

const towerSlice = codecs.towerSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final towerRulesProvider = Provider<TowerRules>(
  (ref) => throw StateError('towerRulesProvider must be overridden'),
);

final towerProvider = Provider<int>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(towerSlice))),
);

const _turnKey = 'tower';

/// Lượt leo tháp thêm mỗi ngày. App nối với quyền VIP.
final towerBonusProvider = Provider<int>((ref) => 0);

final towerTurnsProvider = Provider<int>((ref) {
  final bonus = ref.watch(towerBonusProvider);
  final left =
      ref.watch(towerRulesProvider).turns +
      bonus -
      ref.watch(dailyProvider).of(_turnKey);
  return left < 0 ? 0 : left;
});

/// Đội giữ một tầng.
final towerFloorProvider = Provider.family<BattleSide, int>((ref, floor) {
  final heroes = ref.watch(heroesProvider);
  final stage = ref.watch(campaignMapProvider).stage(Difficulty.normal, floor);
  final members = StageEnemies.membersOf(
    stage,
    heroes,
    extraScale: ref.watch(towerRulesProvider).scale,
  );
  return BattleSide(
    name: AppStrings.stageEnemy(
      heroes[stage.bossId ?? stage.enemies.first.heroId]!.name,
    ),
    power: StageEnemies.powerOf(members),
    members: members,
  );
});

final towerControllerProvider = Provider<TowerController>(TowerController.new);

class TowerController {
  TowerController(this._ref);

  final Ref _ref;

  bool get _isFirst =>
      (_ref.read(activityProvider).total[Activity.tower] ?? 0) == 0;

  /// Trận của tầng kế tiếp; null khi hết lượt hoặc đã lên tới đỉnh.
  BattleMission? nextMission() {
    final floor = _ref.read(towerProvider) + 1;
    return floor > TowerRules.floors || _ref.read(towerTurnsProvider) == 0
        ? null
        : _missionFor(floor);
  }

  BattleMission _missionFor(int floor) => BattleMission(
    rules:
        _ref.read(towerRulesProvider).ruleOf(floor)?.rules ?? BattleRules.none,
    ruleText: _ref.read(towerRulesProvider).ruleOf(floor)?.text,
    title: AppStrings.towerFloor(floor),
    ally: _ref
        .read(squadProvider(LineupKind.campaign))
        .sideNamed(_ref.read(playerNameProvider)),
    enemy: _ref.read(towerFloorProvider(floor)),
    settle: (report) {
      final reward = _ref.read(gameSaveProvider.notifier).commit((draft) {
        // Lần đầu là để học, không tốn lượt.
        if (!_isFirst) _ref.read(dailyMarkerProvider)(draft, _turnKey);
        _ref.read(activityTrackerProvider)(draft, Activity.tower);
        if (!report.isWin || draft.read(towerSlice) != floor - 1) {
          return Reward.none;
        }
        final reward = _ref.read(towerRulesProvider).rewardFor(floor);
        draft.write(towerSlice, floor);
        _ref.read(rewardGranterProvider).grant(draft, reward);
        return reward;
      });
      final again = nextMission();
      return BattleOutcome(
        reward: reward,
        leaveLabel: AppStrings.leaveTower,
        next: report.isWin && again != null ? () => nextMission()! : null,
        nextLabel: AppStrings.towerFloor(floor + 1),
        retry: report.isWin || again == null ? null : () => nextMission()!,
      );
    },
  );

  /// Quét lại các tầng đã qua; null khi hết lượt hoặc chưa qua tầng nào.
  Reward? sweep() {
    final highest = _ref.read(towerProvider);
    if (highest == 0 || _ref.read(towerTurnsProvider) == 0) return null;
    final reward = _ref.read(bountyRewardProvider)(
      _ref.read(towerRulesProvider).sweepFor(highest),
    );
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      _ref.read(dailyMarkerProvider)(draft, _turnKey);
      _ref.read(activityTrackerProvider)(draft, Activity.tower);
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return reward;
  }
}
