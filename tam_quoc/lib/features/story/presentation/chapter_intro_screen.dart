import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../battle/battle_di.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../story_di.dart';
import 'widgets/story_scene.dart';

/// Lời dẫn khi bước vào một chương mới.
class ChapterIntroScreen extends ConsumerWidget {
  const ChapterIntroScreen(this.chapter, {super.key});

  final int chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(campaignMapProvider);
    final bossId = map.chapterStages(Difficulty.normal, chapter).last.bossId;
    final boss = ref.watch(heroesProvider)[bossId]!;
    return StoryScene(
      background: GameBackground.mountain,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
        child: Column(
          children: [
            Text(AppStrings.chapter(chapter), style: storyTitle(22)),
            FittedBox(
              child: Text(map.chapters[chapter - 1], style: storyTitle(46)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: HeroFigure(
                  boss.id,
                  boss.role,
                  height: double.infinity,
                  isFlipped: true,
                ),
              ),
            ),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Text(
                ref.watch(storyProvider)[chapter - 1].intro,
                style: AppTextStyles.body.copyWith(fontSize: 19, height: 1.4),
              ),
            ),
            const SizedBox(height: 16),
            GameButton(
              AppStrings.enterChapter,
              width: 180,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
