import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/power_tag.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../heroes/heroes_di.dart';
import '../domain/entities/profile.dart';
import '../profile_di.dart';
import 'widgets/name_and_face_popup.dart';

/// Cá Nhân: tên, ảnh, cấp chúa công và đội đang ra trận.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerSummaryProvider);
    final progress = ref.watch(progressSummaryProvider);
    final lord = LordLevel.of(ref.watch(profileProvider).exp);
    final team = ref.watch(squadProvider(LineupKind.campaign)).heroes.values;
    final light = AppTextStyles.body.copyWith(
      fontSize: 18,
      color: AppColors.textOnDark,
      shadows: AppTextStyles.inkOutline,
    );
    void edit() => unawaited(showNameAndFace(context));
    void go(String route) => unawaited(Navigator.pushNamed(context, route));

    Widget row(String name, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(name, style: light)),
          Expanded(child: Text(value, style: light)),
        ],
      ),
    );

    return GameScaffold(
      background: GameBackground.room,
      shade: const BoxDecoration(color: Color(0x730A1012)),
      header: const ScreenTitleBar(
        AppStrings.personal,
        trailing: [MoneyChips()],
      ),
      bottom: BackFooter(
        gap: 4,
        actions: [
          _FooterIcon(
            GameIcon.book,
            AppStrings.guide,
            () => go(AppRoutes.guide),
          ),
          _FooterIcon(GameIcon.helmet, AppStrings.changeFace, edit),
          _FooterIcon(
            GameIcon.chest,
            AppStrings.backup,
            () => go(AppRoutes.backup),
          ),
          _FooterIcon(
            GameIcon.gear,
            AppStrings.settings,
            () => go(AppRoutes.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            right: -34,
            bottom: 0,
            top: 120,
            width: 250,
            child: IgnorePointer(
              child: HeroFigure(player.faceId, player.faceRole),
            ),
          ),
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameTap(
                    onTap: edit,
                    label: AppStrings.nameAndFace,
                    child: Row(
                      children: [
                        HeroFace(
                          player.faceId,
                          player.faceRole,
                          player.faceFaction,
                          size: 78,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  player.name,
                                  style: AppTextStyles.display(
                                    28,
                                    color: AppColors.textSelected,
                                  ).copyWith(shadows: AppTextStyles.inkOutline),
                                ),
                              ),
                              const SizedBox(height: 4),
                              PowerTag(player.power),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 210,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        row(AppStrings.lordLevel, '${progress.level}'),
                        row(AppStrings.stageRow, progress.stage),
                        row(
                          AppStrings.heroCount,
                          '${progress.heroes} / '
                          '${ref.watch(heroesProvider).length}',
                        ),
                        const SizedBox(height: 6),
                        InkProgressBar(lord.exp / lord.need),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.lordExp(
                            formatThousands(lord.exp),
                            formatThousands(lord.need),
                            lord.level + 1,
                          ),
                          style: light.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 14),
                        PaperPanel(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Text(
                                AppStrings.showcase,
                                style: AppTextStyles.display(21),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 5,
                                runSpacing: 6,
                                children: [
                                  for (final hero in team)
                                    SizedBox(
                                      width: 56,
                                      child: HeroCard(
                                        heroId: hero.id,
                                        name: hero.profile.name,
                                        faction: hero.profile.faction,
                                        role: hero.profile.role,
                                        rarity: hero.profile.rarity,
                                        stars: hero.owned.stars,
                                        height: 104,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterIcon extends StatelessWidget {
  const _FooterIcon(this.icon, this.name, this.onTap);

  final GameIcon icon;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    child: SizedBox(
      width: 66,
      height: 56,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GameIconView(icon, size: 32),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              style: AppTextStyles.body.copyWith(
                fontSize: 15,
                height: 1.2,
                color: AppColors.textOnDark,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
