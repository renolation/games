import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/game_feature.dart';
import '../../../../core/entities/game_resource.dart';
import '../../../../core/widgets/back_footer.dart';
import '../../../../core/widgets/game_scaffold.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/money_chips.dart';
import '../../../../core/widgets/news_dot.dart';
import '../../../../core/widgets/screen_title_bar.dart';
import '../../../campaign/campaign_di.dart';
import '../../../campaign/domain/entities/stage.dart';
import '../../domain/entities/roster_hero.dart';
import '../../heroes_di.dart';

/// Ba khu nuôi một tướng, đổi qua lại ở thanh dưới.
enum HeroCareTab { training, stars, gear }

/// Khung chung của các màn nuôi tướng: tên và hình ở trên, tấm giấy ở dưới.
class HeroCareLayout extends ConsumerWidget {
  const HeroCareLayout({
    required this.title,
    required this.hero,
    required this.tab,
    required this.panel,
    this.subtitle,
    this.resources = const [GameResource.gold, GameResource.jade],
    this.around,
    super.key,
  });

  final String title;
  final RosterHero hero;
  final HeroCareTab tab;
  final Widget panel;
  final String? subtitle;
  final List<GameResource> resources;

  /// Các ô đặt chồng quanh hình tướng.
  final Widget? around;

  void _open(BuildContext context, WidgetRef ref, HeroCareTab next) {
    if (next == HeroCareTab.gear &&
        !ref.read(featureOpenProvider(GameFeature.equipment))) {
      return showGameToast(
        context,
        AppStrings.lockedFeature(
          AppStrings.gear,
          Stage.labelOf(GameFeature.equipment.unlockStage),
        ),
      );
    }
    unawaited(
      Navigator.pushReplacementNamed(context, switch (next) {
        HeroCareTab.training => AppRoutes.heroTraining,
        HeroCareTab.stars => AppRoutes.heroStars,
        HeroCareTab.gear => AppRoutes.heroGear,
      }, arguments: hero.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todo = ref.watch(heroTodoProvider(hero.id));
    final around = this.around;
    final subtitle = this.subtitle;
    return GameScaffold(
      background: GameBackground.mountain,
      header: ScreenTitleBar(title, trailing: [MoneyChips(resources)]),
      bottom: BackFooter(
        gap: 5,
        actions: [
          for (final (next, label, hasNews) in [
            (HeroCareTab.training, AppStrings.train, todo.breakthrough),
            (HeroCareTab.stars, AppStrings.starUp, todo.star),
            (HeroCareTab.gear, AppStrings.gear, todo.gear),
          ])
            _Pill(
              label,
              isSelected: next == tab,
              hasNews: hasNews && next != tab,
              onTap: next == tab ? null : () => _open(context, ref, next),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    left: around == null ? 0 : 70,
                    right: around == null ? 0 : 70,
                    top: 40,
                    child: HeroFigure(hero.id, hero.profile.role),
                  ),
                  Positioned(
                    left: 6,
                    top: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hero.profile.name,
                          style: AppTextStyles.display(
                            28,
                            color: AppColors.textOnDark,
                          ).copyWith(shadows: AppTextStyles.inkOutline),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textOnDark,
                              shadows: AppTextStyles.inkOutline,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (around != null) Positioned.fill(top: 74, child: around),
                ],
              ),
            ),
            const SizedBox(height: 8),
            panel,
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(
    this.label, {
    required this.isSelected,
    required this.hasNews,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool hasNews;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isSelected,
    label: hasNews ? '$label, ${AppStrings.hasNews}' : label,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold, width: 2),
            color: isSelected ? const Color(0xFFD9B060) : AppColors.teal,
          ),
          child: Text(
            label,
            style: AppTextStyles.display(
              15.5,
              color: isSelected ? AppColors.ink : AppColors.textOnDark,
            ),
          ),
        ),
        if (hasNews) const Positioned(right: -2, top: -4, child: NewsDot()),
      ],
    ),
  );
}
