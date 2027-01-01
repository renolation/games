import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/bounty.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_member.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/lineup.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import '../profile/profile_di.dart';
import 'data/campaign_codecs.dart' as codecs;
import 'domain/entities/campaign_progress.dart';
import 'domain/entities/idle_rules.dart';
import 'domain/entities/milestone.dart';
import 'domain/entities/stage.dart';
import 'domain/services/stage_enemies.dart';

const campaignSlice = codecs.campaignSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final campaignMapProvider = Provider<CampaignMap>(
  (ref) => throw StateError('campaignMapProvider must be overridden'),
);

final milestonesProvider = Provider<List<Milestone>>(
  (ref) => throw StateError('milestonesProvider must be overridden'),
);

final idleRulesProvider = Provider<IdleRules>(
  (ref) => throw StateError('idleRulesProvider must be overridden'),
);

/// Có quà tiến độ chưa nhận.
final hasMilestoneRewardProvider = Provider<bool>((ref) {
  final progress = ref.watch(campaignProvider);
  return ref
      .watch(milestonesProvider)
      .any((m) => progress.statusOf(m) == MilestoneStatus.ready);
});

/// Tính năng đã mở theo số ải Thường đã qua.
final featureOpenProvider = Provider.family<bool, GameFeature>(
  (ref, feature) =>
      ref.watch(campaignProvider).normalCleared >= feature.unlockStage,
);

/// Tăng thu nhập treo máy từ công trình. App nối với Trú Địa.
final idleBoostProvider = Provider<({double gold, double exp})>(
  (ref) => (gold: 1, exp: 1),
);

/// Đội địch ở tám ải Thường kế tiếp, để Ra Trận Nhanh đánh thử.
final upcomingRivalsProvider = Provider<List<List<BattleMember>>>((ref) {
  final heroes = ref.watch(heroesProvider);
  final map = ref.watch(campaignMapProvider);
  final cleared = ref.watch(campaignProvider).normalCleared;
  // Gần hết bản đồ thì lấy tám ải cuối.
  final first = min(cleared, Stage.count - 8) + 1;
  return [
    for (var number = first; number < first + 8; number++)
      StageEnemies.membersOf(map.stage(Difficulty.normal, number), heroes),
  ];
});

/// Đổi quà tính theo phút treo máy thành quà thật ở tiến độ hiện tại.
final bountyRewardProvider = Provider<Reward Function(Bounty)>((ref) {
  final progress = ref.watch(campaignProvider);
  final rules = ref.watch(idleRulesProvider);
  return (bounty) =>
      rules
          .earned(progress, Duration(minutes: bounty.idleMinutes))
          .resourcesOnly +
      bounty.fixed;
});

/// Kho treo máy tối đa. App nối với quyền VIP.
final idleCapacityProvider = Provider<Duration>(
  (ref) => ref.watch(idleRulesProvider).capacity,
);

final campaignProvider = Provider<CampaignProgress>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(campaignSlice))),
);

/// Có hướng dẫn đang đợi ở bản đồ không. Khi có thì màn thắng không mời đánh
/// tiếp: đi thẳng là bỏ lỡ bước nâng đội và thua ngay ải sau. App nối với
/// `tutorial`.
final isGuideWaitingProvider = Provider<bool Function()>(
  (ref) =>
      () => false,
);

/// Ải kế tiếp ở độ khó đang chọn; null khi đã hết ải đánh được.
final nextStageProvider = Provider<Stage?>((ref) {
  final progress = ref.watch(campaignProvider);
  final number = progress.nextStage(progress.difficulty);
  return number == null
      ? null
      : ref.watch(campaignMapProvider).stage(progress.difficulty, number);
});

typedef IdleStore = ({Duration time, Duration capacity, Reward reward});

final campaignControllerProvider = Provider<CampaignController>(
  CampaignController.new,
);

class CampaignController {
  CampaignController(this._ref);

  final Ref _ref;

  static const _lordExpPerStage = 100;

  BattleSide enemySide(Stage stage) {
    final members = StageEnemies.membersOf(stage, _ref.read(heroesProvider));
    return BattleSide(
      name: AppStrings.stageEnemy(
        _ref
            .read(heroesProvider)[stage.bossId ?? stage.enemies.first.heroId]!
            .name,
      ),
      power: StageEnemies.powerOf(members),
      members: members,
    );
  }

  /// Trận của ải kế tiếp ở độ khó đang chọn.
  BattleMission? nextMission() {
    final stage = _ref.read(nextStageProvider);
    return stage == null ? null : missionFor(stage);
  }

  BattleMission missionFor(Stage stage) => BattleMission(
    title: AppStrings.stage(stage.label),
    ally: _ref
        .read(squadProvider(LineupKind.campaign))
        .sideNamed(_ref.read(playerNameProvider)),
    enemy: enemySide(stage),
    storyChapter: _hasStory(stage) ? stage.chapter : null,
    settle: (report) {
      if (!report.isWin) {
        _ref.read(gameSaveProvider.notifier).commit((draft) {
          _track(draft, Activity.battle);
          _track(draft, Activity.defeat);
          draft.update(
            campaignSlice,
            (progress) => progress.copyWith(hasJustLost: true),
          );
        });
        return BattleOutcome(retry: () => missionFor(stage));
      }
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        _track(draft, Activity.battle);
        final progress = draft.read(campaignSlice);
        final cleared = progress.clear(stage);
        // Thưởng chỉ trả một lần, dù ải này được đánh lại bằng cách nào.
        if (identical(cleared, progress)) return;
        draft
          ..write(campaignSlice, _openIdle(cleared))
          ..update(
            profileSlice,
            (profile) => profile.copyWith(exp: profile.exp + _lordExpPerStage),
          );
        _track(draft, Activity.stageCleared);
        _ref.read(rewardGranterProvider).grant(draft, stage.reward);
      });
      final next = _ref.read(nextStageProvider);
      return BattleOutcome(
        reward: stage.reward,
        next:
            next == null || stage.isBoss || _ref.read(isGuideWaitingProvider)()
            ? null
            : () => missionFor(next),
        nextLabel: next == null ? null : AppStrings.nextStage(next.label),
        leaveRoute: _hasStory(stage) ? AppRoutes.chapterEnd : null,
        leaveArgument: stage.chapter,
        leaveLabel: _hasStory(stage) ? AppStrings.chapterEnd : null,
      );
    },
  );

  /// Cốt truyện chỉ kể một lần, ở trùm mức Thường.
  static bool _hasStory(Stage stage) =>
      stage.isBoss && stage.difficulty == Difficulty.normal;

  /// Vừa qua ải mở treo máy thì kho có sẵn vài giờ đầu.
  CampaignProgress _openIdle(CampaignProgress progress) =>
      progress.idleSince != null ||
          progress.normalCleared < GameFeature.idle.unlockStage
      ? progress
      : progress.copyWith(
          idleSince: _ref
              .read(clockProvider)()
              .subtract(_ref.read(idleRulesProvider).startWith),
        );

  /// Thu nhập treo máy đang có trong kho.
  IdleStore idleStore() {
    final progress = _ref.read(campaignProvider);
    final rules = _ref.read(idleRulesProvider);
    final now = _ref.read(clockProvider)();
    final capacity = _ref.read(idleCapacityProvider);
    final time = rules.storedTime(progress, now, capacity: capacity);
    return (time: time, capacity: capacity, reward: idleGain(time));
  }

  /// Phần kiếm được nếu treo máy thêm [time].
  Reward idleGain(Duration time) {
    final boost = _ref.read(idleBoostProvider);
    return _ref
        .read(idleRulesProvider)
        .earned(
          _ref.read(campaignProvider),
          time,
          goldBoost: boost.gold,
          expBoost: boost.exp,
        );
  }

  /// Bản lưu thiếu mốc treo máy, hoặc giờ máy từng bị chỉnh tới tương lai xa,
  /// thì tính lại từ bây giờ. Không làm vậy thì kho đứng ở 0 mãi.
  void repairIdle() {
    final now = _ref.read(clockProvider)();
    final progress = _ref.read(campaignProvider);
    if (progress.normalCleared < GameFeature.idle.unlockStage) return;
    final since = progress.idleSince;
    if (since != null && since.difference(now) <= const Duration(days: 1)) {
      return;
    }
    _ref
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) =>
              draft.write(campaignSlice, progress.copyWith(idleSince: now)),
        );
  }

  /// Lấy hết kho; null khi chưa có gì.
  Reward? claimIdle() {
    final now = _ref.read(clockProvider)();
    final progress = _ref.read(campaignProvider);
    final reward = idleStore().reward;
    if (reward.isEmpty) return null;
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.write(campaignSlice, progress.copyWith(idleSince: now));
      _track(draft, Activity.idleClaim);
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return reward;
  }

  void _track(SaveDraft draft, Activity activity) =>
      _ref.read(activityTrackerProvider)(draft, activity);

  void selectDifficulty(Difficulty difficulty) => _ref
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(
          campaignSlice,
          (progress) => progress.copyWith(difficulty: difficulty),
        ),
      );

  /// Nhận quà tiến độ; false khi chưa tới hoặc đã nhận.
  bool claimMilestone(Milestone milestone) =>
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        final progress = draft.read(campaignSlice);
        if (progress.statusOf(milestone) != MilestoneStatus.ready) return false;
        draft.write(
          campaignSlice,
          progress.copyWith(
            claimedMilestones: {...progress.claimedMilestones, milestone.stage},
          ),
        );
        _ref.read(rewardGranterProvider).grant(draft, milestone.reward);
        return true;
      });
}
