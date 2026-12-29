import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../../inventory/inventory_di.dart';
import '../recruit_di.dart';
import 'recruit_actions.dart';
import 'widgets/recruit_rates.dart';

/// Điểm Tướng Đài: đài Cao Cấp và đài Tâm Điểm.
class RecruitScreen extends ConsumerStatefulWidget {
  const RecruitScreen({super.key});

  @override
  ConsumerState<RecruitScreen> createState() => _RecruitScreenState();
}

class _RecruitScreenState extends ConsumerState<RecruitScreen> {
  RecruitStand _stand = RecruitStand.premium;

  @override
  Widget build(BuildContext context) {
    final isFocus = _stand == RecruitStand.focus;
    final state = ref.watch(recruitProvider);
    final rules = ref.watch(recruitRulesProvider);
    final left = ref.watch(recruiterProvider).drawsUntilSsr(state);
    final hasFree = !isFocus && ref.watch(hasFreeDrawProvider);
    final focus = ref.watch(focusHeroProvider);
    final hero = ref.watch(heroesProvider)[focus.heroId]!;

    return GameScaffold(
      background: GameBackground.night,
      header: ScreenTitleBar(
        isFocus ? AppStrings.recruitFocus : AppStrings.recruit,
        trailing: const [
          MoneyChips([GameResource.recruitOrder, GameResource.jade]),
        ],
      ),
      bottom: BackFooter(
        actions: [
          for (final stand in RecruitStand.values.reversed)
            GameButton(
              stand == RecruitStand.focus
                  ? AppStrings.recruitFocus
                  : AppStrings.recruitPremium,
              style: stand == _stand
                  ? GameButtonStyle.gold
                  : GameButtonStyle.teal,
              width: 116,
              isSmall: true,
              onPressed: () => setState(() => _stand = stand),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: isFocus ? _FocusHero(hero) : const _Showcase(),
                ),
                Positioned(
                  left: 4,
                  top: 6,
                  child: Column(
                    children: [
                      RoundIconButton(
                        icon: GameIcon.chest,
                        label: AppStrings.recruitMilestoneIcon(
                          state.total % rules.milestoneDraws,
                          rules.milestoneDraws,
                        ),
                        hasNews: ref.watch(hasRecruitMilestoneProvider),
                        onPressed: () => unawaited(_showMilestone(context)),
                      ),
                      const SizedBox(height: 8),
                      RoundIconButton(
                        icon: GameIcon.scroll,
                        label: AppStrings.recruitRates,
                        onPressed: () => unawaited(showRecruitRates(context)),
                      ),
                      const SizedBox(height: 8),
                      RoundIconButton(
                        icon: GameIcon.video,
                        label: AppStrings.watchVideo,
                        onPressed: () => unawaited(
                          Navigator.pushNamed(context, AppRoutes.videos),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isFocus)
                  Positioned(
                    right: 12,
                    top: 6,
                    child: _FocusTitle(hero, daysLeft: focus.daysLeft),
                  ),
              ],
            ),
          ),
          if (isFocus)
            _FocusRules(hero, isSure: state.isFocusSure, left: left)
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text.rich(
                TextSpan(
                  text: '${AppStrings.recruitPity(left)}\n',
                  children: [
                    TextSpan(
                      text: [
                        for (final rarity in Rarity.values)
                          '${AppStrings.rarity(rarity)} '
                              '${formatDecimal(rules.rates[rarity]!)}%',
                      ].join(' · '),
                      style: const TextStyle(color: Color(0xFFFFD79A)),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textOnDark,
                  fontSize: 17,
                  shadows: AppTextStyles.inkOutline,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CoachTarget(
                  'recruit.one',
                  child: GameButton(
                    AppStrings.recruitOne,
                    subtitle: hasFree
                        ? AppStrings.recruitFree
                        : AppStrings.recruitOrders(1),
                    style: GameButtonStyle.blue,
                    width: 164,
                    onPressed: () =>
                        unawaited(drawHeroes(context, ref, _stand, 1)),
                  ),
                ),
                const SizedBox(width: 14),
                CoachTarget(
                  'recruit.ten',
                  child: GameButton(
                    AppStrings.recruitTen,
                    subtitle: AppStrings.recruitOrders(10),
                    width: 164,
                    onPressed: () =>
                        unawaited(drawHeroes(context, ref, _stand, 10)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMilestone(BuildContext context) => showGamePopup<void>(
    context,
    title: AppStrings.recruitMilestone,
    builder: (_) => const _MilestoneDetails(),
    actions: (context) => [const _ClaimMilestone()],
  );
}

/// Ba tướng đứng chào ở đài Cao Cấp.
class _Showcase extends ConsumerWidget {
  const _Showcase();

  static const _cast = ['truong_lieu', 'gia_cat_luong', 'chu_du'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    Widget figure(int index, double height) {
      final hero = heroes[_cast[index]]!;
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: HeroFigure(
              hero.id,
              hero.role,
              height: height,
              isFlipped: index == 1,
            ),
          ),
          Text(
            hero.name,
            maxLines: 1,
            style: AppTextStyles.display(
              index == 2 ? 24 : 18,
              color: AppColors.textSelected,
            ).copyWith(shadows: AppTextStyles.inkOutline),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Positioned(
          left: 0,
          width: 150,
          top: 150,
          bottom: 60,
          child: figure(0, 196),
        ),
        Positioned(
          right: 0,
          width: 150,
          top: 150,
          bottom: 60,
          child: figure(1, 196),
        ),
        Positioned(
          left: 80,
          right: 80,
          top: 80,
          bottom: 6,
          child: figure(2, 290),
        ),
      ],
    );
  }
}

class _FocusHero extends StatelessWidget {
  const _FocusHero(this.hero);

  final HeroProfile hero;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(40, 90, 40, 6),
    child: HeroFigure(hero.id, hero.role),
  );
}

class _FocusTitle extends StatelessWidget {
  const _FocusTitle(this.hero, {required this.daysLeft});

  final HeroProfile hero;
  final int daysLeft;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        hero.name,
        style: AppTextStyles.display(
          36,
          color: AppColors.textSelected,
        ).copyWith(shadows: AppTextStyles.inkOutline, height: 1.1),
      ),
      Text(
        '${AppStrings.heroKind(AppStrings.faction(hero.faction), AppStrings.role(hero.role))}'
        ' · ${AppStrings.rarity(hero.rarity)}\n'
        '${hero.ultimate.name}\n${AppStrings.daysLeft(daysLeft)}',
        textAlign: TextAlign.right,
        style: AppTextStyles.body.copyWith(
          color: AppColors.textOnDark,
          shadows: AppTextStyles.inkOutline,
        ),
      ),
    ],
  );
}

class _FocusRules extends ConsumerWidget {
  const _FocusRules(this.hero, {required this.isSure, required this.left});

  final HeroProfile hero;
  final bool isSure;
  final int left;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recruitRulesProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Text(
          '${AppStrings.recruitFocusRule(formatDecimal(rules.rates[Rarity.ssr]!), formatDecimal(rules.focusShare), hero.name)} '
          '${isSure ? AppStrings.recruitFocusSure(hero.name) : AppStrings.recruitFocusMiss(hero.name)}\n'
          '${AppStrings.recruitPity(left)}.',
        ),
      ),
    );
  }
}

class _MilestoneDetails extends ConsumerWidget {
  const _MilestoneDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recruitRulesProvider);
    final state = ref.watch(recruitProvider);
    return Column(
      children: [
        Text(
          AppStrings.recruitMilestoneHint(
            state.total - state.claimedMilestones * rules.milestoneDraws,
            rules.milestoneDraws,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        RewardTiles(ref.watch(rewardTilesProvider)(rules.milestoneReward)),
      ],
    );
  }
}

class _ClaimMilestone extends ConsumerWidget {
  const _ClaimMilestone();

  @override
  Widget build(BuildContext context, WidgetRef ref) => GameButton(
    AppStrings.claim,
    width: 150,
    onPressed: ref.watch(hasRecruitMilestoneProvider)
        ? () {
            ref.read(recruitControllerProvider).claimMilestone();
            Navigator.pop(context);
          }
        : null,
  );
}
