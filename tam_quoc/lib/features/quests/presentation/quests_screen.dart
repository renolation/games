import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/activity.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tab_bar.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/quest_book.dart';
import '../quests_di.dart';
import 'widgets/chest_track.dart';

/// Nhiệm Vụ: việc hằng ngày, hằng tuần và mục tiêu theo chương.
class QuestsScreen extends ConsumerStatefulWidget {
  const QuestsScreen({super.key});

  @override
  ConsumerState<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends ConsumerState<QuestsScreen> {
  QuestBoardKind _kind = QuestBoardKind.daily;

  void _openChest(int chest) {
    final reward = ref.read(questControllerProvider).openChest(_kind, chest);
    if (reward == null) {
      return showGameToast(
        context,
        AppStrings.questChestAt(QuestBook.pointsAt(chest)),
      );
    }
    unawaited(
      showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
    );
  }

  void _claim(QuestRow row) {
    final reward = ref.read(questControllerProvider).claim(_kind, row.key);
    if (reward == null) return;
    if (!reward.isEmpty) {
      unawaited(
        showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
      );
      return;
    }
    ref.read(gameAudioProvider).play(SoundEffect.reward);
    showGameToast(context, AppStrings.gotPoints(row.points));
  }

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(questBoardProvider(_kind));
    // Dòng nhận được lên đầu, dòng đã nhận xuống cuối.
    int rank(QuestRow row) => row.canClaim
        ? 0
        : row.isClaimed
        ? 2
        : 1;
    final rows = [
      for (var place = 0; place < 3; place++)
        ...board.rows.where((row) => rank(row) == place),
    ];
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.quests, trailing: [MoneyChips()]),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            PaperTabs(
              labels: AppStrings.questTabs,
              current: _kind.index,
              onSelected: (tab) =>
                  setState(() => _kind = QuestBoardKind.values[tab]),
            ),
            if (board.rows.isEmpty)
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: 20,
                ),
                child: Text(
                  AppStrings.storyDone,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(fontSize: 18),
                ),
              )
            else ...[
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(switch (_kind) {
                            QuestBoardKind.daily => AppStrings.dailyPoints,
                            QuestBoardKind.weekly => AppStrings.weeklyPoints,
                            QuestBoardKind.story => AppStrings.storyPoints(
                              ref.watch(questLogProvider).chapter + 1,
                            ),
                          }),
                        ),
                        Text(
                          '${min(board.points, 100)} / 100',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ChestTrack(board, onOpen: _openChest),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: PaperPanel(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: rows.length,
                    itemBuilder: (_, index) => _QuestTile(
                      rows[index],
                      isFirst: index == 0,
                      onClaim: () => _claim(rows[index]),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestTile extends ConsumerWidget {
  const _QuestTile(this.row, {required this.isFirst, required this.onClaim});

  final QuestRow row;
  final bool isFirst;
  final VoidCallback onClaim;

  String get _name => switch ((row.task, row.goal)) {
    (final task?, _) => AppStrings.task(task.activity, task.need),
    (_, StoryGoal(:final kind, :final need)) => switch (kind) {
      GoalKind.stage => AppStrings.needStage(Stage.labelOf(need)),
      GoalKind.gear => AppStrings.goalGear(need),
      GoalKind.breakthrough => AppStrings.goalBreakthrough(need),
      GoalKind.heroes => AppStrings.goalHeroes(need),
      GoalKind.tower => AppStrings.goalTower(need),
      GoalKind.hall || GoalKind.barracks || GoalKind.forge =>
        AppStrings.goalBuilding(AppStrings.building(kind.name), need),
    },
    _ => '',
  };

  /// Chỗ làm được việc này: một màn riêng, hoặc một khu ở thanh dưới.
  ({String? route, GameTab? tab}) get _place =>
      switch ((row.task?.activity, row.goal?.kind)) {
        (Activity.recruit, _) ||
        (_, GoalKind.heroes) => (route: AppRoutes.recruit, tab: null),
        (Activity.tower, _) ||
        (_, GoalKind.tower) => (route: AppRoutes.tower, tab: null),
        (Activity.video, _) => (route: AppRoutes.videos, tab: null),
        (Activity.arena, _) => (route: AppRoutes.arena, tab: null),
        (Activity.forge, _) => (route: AppRoutes.forge, tab: null),
        (Activity.heroLevel || Activity.enhance, _) ||
        (
          _,
          GoalKind.gear || GoalKind.breakthrough,
        ) => (route: null, tab: GameTab.heroes),
        (_, GoalKind.hall || GoalKind.barracks || GoalKind.forge) => (
          route: null,
          tab: GameTab.camp,
        ),
        _ => (route: null, tab: GameTab.campaign),
      };

  /// Nơi còn khóa thì báo ải mở, không dẫn vào.
  String? _lockOf(WidgetRef ref) {
    if (row.lockedBy case final feature?) {
      return AppStrings.needStage(Stage.labelOf(feature.unlockStage));
    }
    return null;
  }

  void _go(BuildContext context, WidgetRef ref) {
    final (:route, :tab) = _place;
    if (route != null) {
      return unawaited(Navigator.pushNamed(context, route));
    }
    final lock = ref.read(homeLocksProvider)[tab];
    if (lock != null) return showGameToast(context, lock);
    ref.read(homeTabProvider.notifier).open(tab!);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = AppTextStyles.body.copyWith(
      fontSize: 15,
      color: AppColors.textMuted,
    );
    final lock = _lockOf(ref);
    final button = row.canClaim
        ? GameButton(
            AppStrings.claim,
            isSmall: true,
            width: 84,
            onPressed: onClaim,
          )
        : GameButton(
            AppStrings.questGo,
            isSmall: true,
            style: GameButtonStyle.teal,
            width: 84,
            onPressed: () => _go(context, ref),
          );
    return PaperRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_name, style: AppTextStyles.body.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: InkProgressBar(row.now / row.need, height: 8),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${row.now}/${row.need} · ${AppStrings.points(row.points)}',
                        style: muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (row.isClaimed || lock != null)
            SizedBox(
              width: 84,
              child: Text(
                lock ?? AppStrings.claimed,
                textAlign: TextAlign.center,
                style: muted,
              ),
            )
          else if (isFirst)
            CoachTarget('quests.claim', child: button)
          else
            button,
        ],
      ),
    );
  }
}
