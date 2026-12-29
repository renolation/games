import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../campaign_di.dart';
import '../domain/entities/campaign_progress.dart';
import '../domain/entities/milestone.dart';
import '../domain/entities/stage.dart';

/// Quà nhận khi đi tới các ải mốc của mức Thường.
class MilestonesScreen extends ConsumerWidget {
  const MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(campaignProvider);
    final milestones = ref.watch(milestonesProvider);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.milestones,
        trailing: [MoneyChips()],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            _Current(progress: progress, milestones: milestones),
            const SizedBox(height: 10),
            Expanded(
              child: PaperPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: milestones.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.paperLine),
                  itemBuilder: (_, index) => _MilestoneRow(
                    milestones[index],
                    progress.statusOf(milestones[index]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Current extends StatelessWidget {
  const _Current({required this.progress, required this.milestones});

  final CampaignProgress progress;
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final cleared = progress.normalCleared;
    final target = milestones
        .where((milestone) => milestone.stage > cleared)
        .firstOrNull;
    final from = milestones
        .where((milestone) => milestone.stage <= cleared)
        .fold(0, (last, milestone) => milestone.stage);
    return PaperPanel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const GameIconView(GameIcon.scroll, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.currentStage(
                    Stage.labelOf((cleared + 1).clamp(1, Stage.count)),
                  ),
                  style: AppTextStyles.body.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                InkProgressBar(
                  target == null ? 1 : (cleared - from) / (target.stage - from),
                ),
              ],
            ),
          ),
          if (target != null) ...[
            const SizedBox(width: 12),
            Text(
              AppStrings.stagesLeft(target.stage - cleared),
              style: AppTextStyles.body.copyWith(
                fontSize: 17,
                color: AppColors.red,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MilestoneRow extends ConsumerWidget {
  const _MilestoneRow(this.milestone, this.status);

  final Milestone milestone;
  final MilestoneStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Opacity(
    opacity: status == MilestoneStatus.claimed ? 0.6 : 1,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              AppStrings.stage(Stage.labelOf(milestone.stage)),
              style: AppTextStyles.display(20).copyWith(height: 1.1),
            ),
          ),
          for (final tile in ref.watch(rewardTilesProvider)(milestone.reward))
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: ItemTile.data(tile, size: 50),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: switch (status) {
                MilestoneStatus.ready => GameButton(
                  AppStrings.claim,
                  isSmall: true,
                  width: 80,
                  onPressed: () {
                    if (ref
                        .read(campaignControllerProvider)
                        .claimMilestone(milestone)) {
                      ref.read(gameAudioProvider).play(SoundEffect.reward);
                    }
                  },
                ),
                MilestoneStatus.claimed => Text(
                  AppStrings.claimed,
                  style: AppTextStyles.display(17, color: AppColors.good),
                ),
                MilestoneStatus.waiting => Text(
                  AppStrings.milestoneWaiting,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    ),
  );
}
