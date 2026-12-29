import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/star_row.dart';
import '../domain/entities/roster_hero.dart';
import '../heroes_controller.dart';
import '../heroes_di.dart';
import 'widgets/hero_care_layout.dart';
import 'widgets/stat_change_row.dart';

/// Tăng bậc: đổi tướng trùng lấy sao.
class HeroStarsScreen extends ConsumerWidget {
  const HeroStarsScreen(this.heroId, {super.key});

  final String heroId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(rosterHeroProvider(heroId))!;
    final need = ref.watch(heroTrainingProvider).nextStarCopies(hero.owned);
    return HeroCareLayout(
      title: AppStrings.starUp,
      hero: hero,
      tab: HeroCareTab.stars,
      subtitle: AppStrings.starHint,
      panel: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: need == null
            ? SizedBox(
                height: 200,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StarRow(hero.owned.stars, size: 28),
                    const SizedBox(height: 10),
                    const Text(AppStrings.starMax),
                  ],
                ),
              )
            : _Details(hero, need),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details(this.hero, this.need);

  final RosterHero hero;
  final int need;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = hero.owned;
    final after = hero.withOwned(owned.copyWith(stars: owned.stars + 1)).stats;
    final isReady = owned.copies >= need;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StarRow(owned.stars, size: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Icon(Icons.arrow_forward_rounded, color: AppColors.red),
            ),
            StarRow(owned.stars + 1, size: 24),
          ],
        ),
        const SizedBox(height: 4),
        StatChangeRow(AppStrings.attack, hero.stats.attack, after.attack),
        StatChangeRow(AppStrings.health, hero.stats.health, after.health),
        StatChangeRow(AppStrings.defense, hero.stats.defense, after.defense),
        const SizedBox(height: 12),
        Text(
          AppStrings.starCopies(hero.profile.name, owned.copies, need),
          style: AppTextStyles.display(18),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < need; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Opacity(
                  opacity: i < owned.copies ? 1 : 0.35,
                  child: HeroFace(
                    hero.id,
                    hero.profile.role,
                    hero.profile.faction,
                    size: 60,
                    isSelected: i < owned.copies,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.starSource,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            fontSize: 15,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!isReady) ...[
              GameButton(
                AppStrings.recruit,
                style: GameButtonStyle.teal,
                width: 130,
                onPressed: () =>
                    unawaited(Navigator.pushNamed(context, AppRoutes.recruit)),
              ),
              const SizedBox(width: 12),
            ],
            CoachTarget(
              'stars.go',
              child: GameButton(
                AppStrings.starProgress(owned.copies, need),
                width: 170,
                onPressed: isReady
                    ? () {
                        ref.read(heroesControllerProvider).starUp(hero.id);
                        ref.read(gameAudioProvider).play(SoundEffect.levelUp);
                      }
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
