import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/entities/resource_bag.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/resource_sources.dart';
import '../domain/entities/roster_hero.dart';
import '../heroes_controller.dart';
import '../heroes_di.dart';
import 'widgets/hero_care_layout.dart';
import 'widgets/hero_popups.dart';
import 'widgets/stat_change_row.dart';

/// Đột phá: nâng trần cấp và mở nội tại.
class HeroBreakthroughScreen extends ConsumerWidget {
  const HeroBreakthroughScreen(this.heroId, {super.key});

  final String heroId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(rosterHeroProvider(heroId))!;
    final next = ref
        .watch(heroTrainingProvider)
        .nextBreakthrough(
          hero.owned,
          maxLevel: ref.watch(maxHeroLevelProvider),
        );

    void breakThrough(ResourceBag cost) {
      if (ref.read(heroesControllerProvider).breakThrough(heroId)) {
        ref.read(gameAudioProvider).play(SoundEffect.levelUp);
        // Trần mới đã mở, quay về để lên cấp tiếp.
        showGameToast(context, AppStrings.newLevelCap(next!.to));
        return Navigator.pop(context);
      }
      unawaited(
        showNotEnough(
          context,
          cost: cost,
          wallet: ref.read(walletProvider),
          sources: resourceSources(context, ref),
        ),
      );
    }

    return HeroCareLayout(
      title: AppStrings.goBreakthrough,
      hero: hero,
      tab: HeroCareTab.training,
      subtitle: hero.owned.isAtCap
          ? '${AppStrings.levelNow(hero.owned.level)} · '
                '${AppStrings.breakthroughReady}'
          : AppStrings.levelNow(hero.owned.level),
      resources: const [GameResource.breakthroughPill, GameResource.gold],
      panel: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: next == null
            ? const SizedBox(
                height: 160,
                child: Center(child: Text(AppStrings.maxLevelReached)),
              )
            : _Details(
                hero: hero,
                newCap: next.to,
                cost: next.cost,
                onBreakThrough: hero.owned.isAtCap
                    ? () => breakThrough(next.cost)
                    : null,
              ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({
    required this.hero,
    required this.newCap,
    required this.cost,
    required this.onBreakThrough,
  });

  final RosterHero hero;
  final int newCap;
  final ResourceBag cost;
  final VoidCallback? onBreakThrough;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = hero.owned;
    final wallet = ref.watch(walletProvider);
    final after = hero.withOwned(
      owned.copyWith(breakthrough: owned.breakthrough + 1),
    );
    final before = heroSkills(hero);
    final opened = [
      for (final (index, skill) in heroSkills(after).indexed)
        if (skill.isUnlocked && !before[index].isUnlocked) skill,
    ].firstOrNull;
    return Column(
      children: [
        Text.rich(
          TextSpan(
            style: AppTextStyles.display(25),
            children: [
              TextSpan(text: '${AppStrings.levelCap(owned.levelCap)}  →  '),
              TextSpan(
                text: AppStrings.levelCap(newCap),
                style: const TextStyle(color: AppColors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        StatChangeRow(AppStrings.attack, hero.stats.attack, after.stats.attack),
        StatChangeRow(AppStrings.health, hero.stats.health, after.stats.health),
        const SizedBox(height: 10),
        if (opened != null) ...[
          _PassiveNote(opened),
          const SizedBox(height: 10),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final MapEntry(key: resource, value: need) in cost.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ItemTile(
                  icon: GameIcon.of(resource),
                  name: AppStrings.resource(resource),
                  quantity: resource == GameResource.gold
                      ? formatCompact(need)
                      : '${formatCompact(wallet[resource])}/$need',
                  color: ItemTile.resourceColors[resource]!,
                  size: 60,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (onBreakThrough == null)
          SizedBox(
            height: 48,
            child: Center(
              child: Text(AppStrings.breakthroughAt(owned.levelCap)),
            ),
          )
        else
          CoachTarget(
            'breakthrough.go',
            child: GameButton(
              AppStrings.goBreakthrough,
              width: 194,
              onPressed: onBreakThrough,
            ),
          ),
      ],
    );
  }
}

class _PassiveNote extends StatelessWidget {
  const _PassiveNote(this.skill);

  final SkillEntry skill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: AppColors.paperEdge,
      border: Border.all(color: AppColors.paperOrnament),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.teal,
            border: Border.all(color: AppColors.gold, width: 2),
          ),
          child: Center(child: GameIconView(skill.icon, size: 28)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.unlocksPassive(skill.name)),
              Text(
                skill.text,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.2,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
