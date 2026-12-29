import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../../../core/widgets/reward_popup.dart';
import '../../../battle/battle_di.dart';
import '../../../heroes/heroes_di.dart';
import '../../inventory_controller.dart';
import '../../inventory_di.dart';

/// Ghép mảnh rồi báo tướng vừa về.
void mergeShards(BuildContext context, WidgetRef ref, String heroId) {
  final isNew = !ref.read(rosterProvider).heroes.containsKey(heroId);
  if (!ref.read(inventoryControllerProvider).merge(heroId)) return;
  unawaited(
    showRewards(
      context,
      title: AppStrings.got,
      message: AppStrings.mergeDone(
        ref.read(heroesProvider)[heroId]!.name,
        isNew: isNew,
      ),
      tiles: ref.read(rewardTilesProvider)(Reward(heroes: [heroId])),
    ),
  );
}

/// Mảnh của từng tướng và nút ghép.
class ShardList extends ConsumerWidget {
  const ShardList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final piles = ref.watch(shardPilesProvider);
    if (piles.isEmpty) {
      return const Center(child: Text(AppStrings.bagEmpty));
    }
    final heroes = ref.watch(heroesProvider);
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: piles.length,
      separatorBuilder: (_, _) => const SizedBox(
        height: 1,
        child: ColoredBox(color: AppColors.paperLine),
      ),
      itemBuilder: (context, index) {
        final (:heroId, :count, :need) = piles[index];
        final hero = heroes[heroId]!;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          child: Row(
            children: [
              HeroFace(heroId, hero.role, hero.faction, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${hero.name} · ${AppStrings.rarity(hero.rarity)}'),
                    InkProgressBar(count / need, height: 9),
                    Text(
                      AppStrings.shardCount(count, need),
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (count >= need)
                GameButton(
                  AppStrings.merge,
                  isSmall: true,
                  width: 80,
                  onPressed: () => mergeShards(context, ref, heroId),
                )
              else
                GameButton(
                  AppStrings.find,
                  style: GameButtonStyle.teal,
                  isSmall: true,
                  width: 80,
                  onPressed: () => unawaited(
                    Navigator.pushNamed(
                      context,
                      AppRoutes.hero,
                      arguments: heroId,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
