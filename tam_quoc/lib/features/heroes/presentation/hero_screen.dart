import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/lock_icon.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/power_tag.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../../core/widgets/star_row.dart';
import '../../../core/widgets/trait_tag.dart';
import '../../battle/battle_di.dart';
import '../domain/entities/roster.dart';
import '../domain/entities/roster_hero.dart';
import '../heroes_di.dart';
import 'widgets/hero_popups.dart';

/// Chi tiết một tướng, kể cả tướng chưa có.
class HeroScreen extends ConsumerWidget {
  const HeroScreen(this.heroId, {super.key});

  final String heroId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(heroesProvider)[heroId]!;
    final owned = ref.watch(rosterHeroProvider(heroId));
    // Tướng chưa có hiện chỉ số lúc mới về, để người chơi biết mà mong.
    final hero =
        owned ?? RosterHero(profile: profile, owned: const OwnedHero());

    void open(String route) =>
        unawaited(Navigator.pushNamed(context, route, arguments: heroId));

    return GameScaffold(
      background: GameBackground.mountain,
      header: const ScreenTitleBar(AppStrings.heroes, trailing: [MoneyChips()]),
      bottom: BackFooter(
        actions: [
          if (owned != null)
            GameButton(
              AppStrings.train,
              style: GameButtonStyle.gold,
              width: 130,
              onPressed: () => open(AppRoutes.heroTraining),
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            left: 20,
            right: 50,
            top: 96,
            bottom: 128,
            child: Opacity(
              opacity: owned == null ? 0.55 : 1,
              child: HeroFigure(heroId, profile.role),
            ),
          ),
          Positioned(
            left: 14,
            top: 8,
            child: RoundIconButton(
              icon: GameIcon.scroll,
              label: AppStrings.factionRules,
              onPressed: () => unawaited(showFactionRules(context)),
            ),
          ),
          Positioned(
            right: 12,
            top: 0,
            left: 90,
            child: _NamePlate(hero, isOwned: owned != null),
          ),
          Positioned(right: 6, top: 118, child: _SkillColumn(hero)),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _StatBlock(hero)),
                if (owned != null)
                  owned.owned.isAtCap
                      ? _CareDisc(
                          AppStrings.breakthroughDisc,
                          onTap: () => open(AppRoutes.heroBreakthrough),
                        )
                      : _CareDisc(
                          AppStrings.levelUpDisc,
                          onTap: () => open(AppRoutes.heroTraining),
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NamePlate extends StatelessWidget {
  const _NamePlate(this.hero, {required this.isOwned});

  final RosterHero hero;
  final bool isOwned;

  @override
  Widget build(BuildContext context) {
    final profile = hero.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            profile.name,
            style: AppTextStyles.display(
              38,
              color: AppColors.textOnDark,
            ).copyWith(shadows: AppTextStyles.inkOutline, height: 1.15),
          ),
        ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TraitTag.faction(profile.faction),
            TraitTag.rarity(profile.rarity),
            StarRow(hero.owned.stars, size: 18),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isOwned
              ? AppStrings.role(profile.role)
              : '${AppStrings.role(profile.role)} · ${AppStrings.notOwned}',
          style: AppTextStyles.body.copyWith(
            color: AppColors.textOnDark,
            shadows: AppTextStyles.inkOutline,
          ),
        ),
      ],
    );
  }
}

/// Bốn chiêu của tướng: đánh thường, ultimate và hai nội tại.
class _SkillColumn extends StatelessWidget {
  const _SkillColumn(this.hero);

  final RosterHero hero;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in heroSkills(hero))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: 84,
            child: GameTap(
              onTap: () => unawaited(showSkill(context, entry)),
              label: entry.name,
              child: Column(
                children: [
                  Opacity(
                    opacity: entry.isUnlocked ? 1 : 0.6,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.teal,
                        border: Border.all(color: AppColors.gold, width: 2),
                        boxShadow: const [
                          BoxShadow(color: AppColors.ink, spreadRadius: 1.5),
                        ],
                      ),
                      child: Center(
                        child: entry.isUnlocked
                            ? GameIconView(entry.icon, size: 28)
                            : const LockIcon(size: 22),
                      ),
                    ),
                  ),
                  Text(
                    entry.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textOnDark,
                      fontSize: 13,
                      height: 1.1,
                      shadows: AppTextStyles.inkOutline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class _StatBlock extends StatelessWidget {
  const _StatBlock(this.hero);

  final RosterHero hero;

  @override
  Widget build(BuildContext context) {
    final stats = hero.stats;
    Widget pair(String left, String right) => Row(
      children: [
        Expanded(child: Text(left, maxLines: 1)),
        Expanded(child: Text(right, maxLines: 1)),
      ],
    );
    return DefaultTextStyle.merge(
      style: AppTextStyles.body.copyWith(
        color: AppColors.textOnDark,
        shadows: AppTextStyles.inkOutline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PowerTag(hero.power),
          const SizedBox(height: 4),
          Text(AppStrings.levelOf(hero.owned.level, hero.owned.levelCap)),
          pair(
            '${AppStrings.attack} ${formatThousands(stats.attack)}',
            '${AppStrings.defense} ${formatThousands(stats.defense)}',
          ),
          pair(
            '${AppStrings.health} ${formatThousands(stats.health)}',
            '${AppStrings.speed} ${stats.speed}',
          ),
        ],
      ),
    );
  }
}

class _CareDisc extends StatelessWidget {
  const _CareDisc(this.label, {required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: label.replaceAll('\n', ' '),
    child: Container(
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC4502F), Color(0xFF8E2A1E)],
        ),
        border: Border.all(color: AppColors.gold, width: 3),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, spreadRadius: 3),
          BoxShadow(color: Color(0x99F0A53A), blurRadius: 14, spreadRadius: 3),
        ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTextStyles.display(
          25,
          color: AppColors.textOnDark,
        ).copyWith(height: 1.05),
      ),
    ),
  );
}
