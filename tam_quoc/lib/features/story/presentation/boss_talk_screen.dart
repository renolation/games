import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/battle_mission.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../profile/profile_di.dart';
import '../story_di.dart';
import 'widgets/story_scene.dart';

/// Hội thoại trước trùm. Trùm đứng bên phải, phe ta bên trái.
class BossTalkScreen extends ConsumerStatefulWidget {
  const BossTalkScreen(this.mission, {super.key});

  final BattleMission mission;

  @override
  ConsumerState<BossTalkScreen> createState() => _BossTalkScreenState();
}

class _BossTalkScreenState extends ConsumerState<BossTalkScreen> {
  int _line = 0;

  void _fight() => unawaited(
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.battle,
      arguments: widget.mission,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final chapter = widget.mission.storyChapter!;
    final talk = ref.watch(storyProvider)[chapter - 1].talk;
    final heroes = ref.watch(heroesProvider);
    final profile = ref.watch(profileProvider);
    final bossId = ref
        .watch(campaignMapProvider)
        .chapterStages(Difficulty.normal, chapter)
        .last
        .bossId;
    final line = talk[_line];
    final isLast = _line == talk.length - 1;
    final speaker = heroes[line.heroId ?? profile.faceId]!;
    final isBoss = line.heroId == bossId;
    void advance() => isLast ? _fight() : setState(() => _line++);
    return StoryScene(
      background: GameBackground.battlefield,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                AppStrings.beforeBattle(widget.mission.title),
                style: storyTitle(24),
              ),
            ),
            Expanded(
              child: GameTap(
                onTap: isLast ? null : advance,
                label: AppStrings.nextLine,
                child: Align(
                  alignment: Alignment(isBoss ? 0.7 : -0.7, 1),
                  child: HeroFigure(
                    speaker.id,
                    speaker.role,
                    height: 436,
                    isFlipped: isBoss,
                  ),
                ),
              ),
            ),
            GameTap(
              onTap: isLast ? null : advance,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PaperPanel(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 30, 18, 14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 90),
                      child: Text(
                        line.text,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 20,
                          height: 1.36,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -20,
                    left: isBoss ? null : 14,
                    right: isBoss ? 14 : null,
                    child: _NameTag(
                      line.heroId == null ? profile.name : speaker.name,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                StorySkip(onTap: _fight),
                Expanded(
                  child: Text(
                    '${_line + 1}/${talk.length}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textOnDark,
                    ),
                  ),
                ),
                GameButton(
                  isLast ? AppStrings.enterBattle : AppStrings.next,
                  style: isLast ? GameButtonStyle.red : GameButtonStyle.teal,
                  width: 140,
                  onPressed: advance,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NameTag extends StatelessWidget {
  const _NameTag(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.red,
      border: Border.all(color: AppColors.gold, width: 2),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(14),
        bottomRight: Radius.circular(14),
      ),
    ),
    child: Text(
      name,
      style: AppTextStyles.display(22, color: AppColors.textOnDark),
    ),
  );
}
