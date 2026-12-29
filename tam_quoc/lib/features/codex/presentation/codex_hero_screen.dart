import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../heroes/heroes_di.dart';
import '../codex_di.dart';

/// Chuyện của một tướng, các duyên và quà lần đầu gặp.
class CodexHeroScreen extends ConsumerWidget {
  const CodexHeroScreen(this.heroId, {super.key});

  final String heroId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(heroesProvider)[heroId]!;
    final rules = ref.watch(codexRulesProvider);
    final isOwned = ref.watch(rosterProvider).owns(heroId);
    final isWaiting = ref.watch(waitingGiftsProvider).contains(heroId);
    final gift = ref.read(codexControllerProvider).giftOf(heroId);
    final bonds = [
      for (final bond in rules.bonds)
        if (bond.heroIds.contains(heroId)) bond.name,
    ];
    final onDark = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      shadows: AppTextStyles.inkOutline,
    );
    return GameScaffold(
      background: GameBackground.bamboo,
      shade: const BoxDecoration(color: Color(0x59101C1C)),
      header: const ScreenTitleBar(AppStrings.codex, trailing: [MoneyChips()]),
      bottom: BackFooter(
        actions: [
          GameButton(
            AppStrings.codexSkills,
            style: GameButtonStyle.teal,
            width: 140,
            onPressed: () => unawaited(
              Navigator.pushNamed(context, AppRoutes.hero, arguments: heroId),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hero.name,
              style: AppTextStyles.display(
                32,
                color: AppColors.textOnDark,
              ).copyWith(shadows: AppTextStyles.inkOutline, height: 1.15),
            ),
            Text(
              '${AppStrings.rarity(hero.rarity)} · '
              '${AppStrings.faction(hero.faction)} · '
              '${AppStrings.role(hero.role)}',
              style: onDark,
            ),
            Expanded(
              child: Center(
                child: Opacity(
                  opacity: isOwned ? 1 : 0.35,
                  child: HeroFigure(heroId, hero.role),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOwned ? AppStrings.storyOf(hero.name) : AppStrings.notMet,
                    style: AppTextStyles.display(22),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isOwned
                        ? rules.stories[heroId]!
                        : AppStrings.howToMeet(hero.rarity),
                  ),
                  PaperRow(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(AppStrings.bond),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            bonds.join(' · '),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(child: Text(AppStrings.firstMeetGift)),
                      ItemTile.resource(GameResource.jade, gift, size: 44),
                      const SizedBox(width: 10),
                      GameButton(
                        isOwned && !isWaiting
                            ? AppStrings.claimed
                            : AppStrings.claim,
                        isSmall: true,
                        width: 92,
                        onPressed: isWaiting
                            ? () {
                                ref.read(codexControllerProvider).claim({
                                  heroId,
                                });
                                ref
                                    .read(gameAudioProvider)
                                    .play(SoundEffect.reward);
                                showGameToast(
                                  context,
                                  AppStrings.gotJade(gift),
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
