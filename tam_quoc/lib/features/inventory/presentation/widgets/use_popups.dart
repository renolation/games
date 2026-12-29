import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/item_tile.dart';
import '../../../battle/battle_di.dart';
import '../../inventory_controller.dart';
import '../../inventory_di.dart';

/// Kết quả một lần mở rương, để màn mở rương vẽ.
typedef OpenedChests = ({ItemKind chest, int count, Reward reward});

/// Mở rương rồi sang màn kết quả.
void openChests(
  BuildContext context,
  WidgetRef ref,
  ItemKind chest,
  int count, {
  bool replacesScreen = false,
}) {
  final reward = ref.read(inventoryControllerProvider).openChests(chest, count);
  if (reward == null) return;
  final OpenedChests opened = (chest: chest, count: count, reward: reward);
  final navigator = Navigator.of(context);
  unawaited(
    replacesScreen
        ? navigator.pushReplacementNamed(AppRoutes.chest, arguments: opened)
        : navigator.pushNamed(AppRoutes.chest, arguments: opened),
  );
}

/// Chọn số rương muốn mở.
Future<void> showUseChest(BuildContext context, ItemKind chest) =>
    showGamePopup<void>(
      context,
      title: AppStrings.useItem,
      builder: (_) => _ChestCounter(chest),
    );

class _ChestCounter extends ConsumerStatefulWidget {
  const _ChestCounter(this.chest);

  final ItemKind chest;

  @override
  ConsumerState<_ChestCounter> createState() => _ChestCounterState();
}

class _ChestCounterState extends ConsumerState<_ChestCounter> {
  static const _firstPick = 10;

  late final int _have = ref.read(bagProvider).countOf(widget.chest);
  late int _count = _have < _firstPick ? _have : _firstPick;

  void _change(int by) =>
      setState(() => _count = (_count + by).clamp(1, _have));

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(chestRulesProvider);
    Widget step(String label, int by) => GameButton(
      label,
      style: GameButtonStyle.teal,
      isSmall: true,
      width: 54,
      onPressed: () => _change(by),
    );
    return Column(
      children: [
        Row(
          children: [
            ItemTile.data(
              ref
                  .watch(rewardTilesProvider)(
                    Reward(items: {widget.chest: _have}),
                  )
                  .single,
              size: 64,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.item(widget.chest),
                    style: AppTextStyles.display(23),
                  ),
                  Text(
                    AppStrings.itemText(
                      widget.chest,
                      gearChance: rules.gearChance(widget.chest),
                    ),
                    style: AppTextStyles.body.copyWith(height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            step('-10', -10),
            step('-', -1),
            SizedBox(
              width: 64,
              child: Text(
                '$_count',
                textAlign: TextAlign.center,
                style: AppTextStyles.display(30),
              ),
            ),
            step('+', 1),
            step('+10', 10),
          ],
        ),
        GameTap(
          onTap: () => setState(() => _count = _have),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            child: Text(
              AppStrings.useAll(_have),
              style: AppTextStyles.body.copyWith(
                color: AppColors.teal,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        CoachTarget(
          'chest.open',
          child: GameButton(
            AppStrings.openChests(_count),
            width: 200,
            onPressed: () {
              final navigator = Navigator.of(context)..pop();
              openChests(navigator.context, ref, widget.chest, _count);
            },
          ),
        ),
      ],
    );
  }
}

/// Chọn tướng SSR để đổi mảnh tự chọn.
Future<void> showSsrPicker(BuildContext context) => showGamePopup<void>(
  context,
  title: AppStrings.pickSsr,
  builder: (_) => const _SsrGrid(),
);

class _SsrGrid extends ConsumerWidget {
  const _SsrGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bag = ref.watch(bagProvider);
    final need = ref.watch(chestRulesProvider).shardsPerHero[Rarity.ssr]!;
    return Column(
      children: [
        const Text(AppStrings.pickSsrHint, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (final hero in ref.watch(heroesProvider).values)
              if (hero.rarity == Rarity.ssr)
                GameTap(
                  label: hero.name,
                  onTap: () {
                    ref
                        .read(inventoryControllerProvider)
                        .useWildShards(hero.id);
                    Navigator.pop(context);
                  },
                  child: SizedBox(
                    width: 72,
                    child: Column(
                      children: [
                        HeroFace(hero.id, hero.role, hero.faction, size: 54),
                        const SizedBox(height: 2),
                        FittedBox(child: Text(hero.name)),
                        Text(
                          '${bag.shardsOf(hero.id)}/$need',
                          style: AppTextStyles.body.copyWith(
                            fontSize: 14,
                            height: 1.1,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ],
    );
  }
}
