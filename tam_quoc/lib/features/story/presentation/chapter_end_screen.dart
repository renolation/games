import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/campaign_progress.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../inventory/inventory_di.dart';
import '../story_di.dart';
import 'widgets/story_scene.dart';

/// Lời kết sau khi hạ trùm, thưởng đã nhận và chương vừa mở.
class ChapterEndScreen extends ConsumerWidget {
  const ChapterEndScreen(this.chapter, {super.key});

  final int chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(campaignMapProvider);
    final boss = map.chapterStages(Difficulty.normal, chapter).last;
    final next = chapter < map.chapters.length ? chapter + 1 : null;
    final rules = ref.watch(idleRulesProvider);
    final boost = ref.watch(idleBoostProvider).gold;
    String goldAt(int cleared) => formatDecimal(
      rules.goldRate(
        CampaignProgress(cleared: {Difficulty.normal: cleared}),
        boost: boost,
      ),
    );
    return StoryScene(
      background: GameBackground.city,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    RibbonBanner(AppStrings.chapterDone(chapter)),
                    PaperPanel(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        ref.watch(storyProvider)[chapter - 1].ending,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 19,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PaperPanel(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Text(
                            AppStrings.chapterReward,
                            style: AppTextStyles.display(22),
                          ),
                          const SizedBox(height: 10),
                          RewardTiles(
                            ref.watch(rewardTilesProvider)(boss.reward),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            next == null
                                ? AppStrings.allChaptersDone
                                : AppStrings.chapterOpened(
                                    next,
                                    map.chapters[next - 1],
                                  ),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              fontSize: 18,
                              color: AppColors.red,
                            ),
                          ),
                          Text(
                            AppStrings.idleRaised(
                              goldAt(boss.number - Stage.perChapter),
                              goldAt(boss.number),
                            ),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(fontSize: 17),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 14,
              children: [
                GameButton(
                  AppStrings.backToMap,
                  style: GameButtonStyle.teal,
                  width: 150,
                  onPressed: () => Navigator.pop(context),
                ),
                if (next != null)
                  GameButton(
                    AppStrings.chapter(next),
                    width: 150,
                    onPressed: () => unawaited(
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.chapterIntro,
                        arguments: next,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
