import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/resource_sources.dart';
import '../domain/entities/gear.dart';
import '../heroes_controller.dart';
import '../heroes_di.dart';
import 'widgets/gear_picker.dart';
import 'widgets/gear_tile.dart';
import 'widgets/hero_care_layout.dart';

/// Trang bị: bốn ô quanh tướng, đổi và cường hóa món đang chọn.
class HeroGearScreen extends ConsumerStatefulWidget {
  const HeroGearScreen(this.heroId, {super.key});

  final String heroId;

  @override
  ConsumerState<HeroGearScreen> createState() => _HeroGearScreenState();
}

class _HeroGearScreenState extends ConsumerState<HeroGearScreen> {
  GearSlot _slot = GearSlot.weapon;

  void _tapSlot(GearSlot slot, {required bool isWorn}) {
    setState(() => _slot = slot);
    if (!isWorn) unawaited(showGearPicker(context, widget.heroId, slot));
  }

  void _wearBest() {
    final count = ref.read(heroesControllerProvider).equipBest(widget.heroId);
    if (count == 0) showGameToast(context, AppStrings.wearBestAlready);
  }

  @override
  Widget build(BuildContext context) {
    final hero = ref.watch(rosterHeroProvider(widget.heroId))!;
    final armory = ref.watch(armoryProvider);
    final types = ref.watch(heroEconomyProvider).gearTypes;
    final better = ref.watch(gearUpgradesProvider(widget.heroId));
    final worn = {
      for (final MapEntry(key: slot, value: id) in hero.owned.gear.entries)
        slot: ?armory.items[id],
    };

    Widget slotButton(GearSlot slot) {
      final item = worn[slot];
      return CoachTarget(
        'gear.${slot.name}',
        child: GameTap(
          onTap: () => _tapSlot(slot, isWorn: item != null),
          selected: slot == _slot,
          label: item == null
              ? AppStrings.gearSlot(slot)
              : '${AppStrings.gearSlot(slot)}, ${types[item.typeId]!.name}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GearTile(
                    item: item,
                    type: types[item?.typeId],
                    size: 70,
                    isSelected: slot == _slot,
                  ),
                  if (better.contains(slot))
                    const Positioned(right: -4, top: -4, child: NewsDot()),
                ],
              ),
              Text(
                AppStrings.gearSlot(slot),
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textOnDark,
                  shadows: AppTextStyles.inkOutline,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final item = worn[_slot];
    return HeroCareLayout(
      title: AppStrings.gear,
      hero: hero,
      tab: HeroCareTab.gear,
      subtitle: '${AppStrings.power} ${formatThousands(hero.power)}',
      around: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final pair in [
            [GearSlot.weapon, GearSlot.armor],
            [GearSlot.headgear, GearSlot.boots],
          ])
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final slot in pair) slotButton(slot)],
            ),
        ],
      ),
      panel: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              child: item == null
                  ? const _NothingWorn()
                  : _WornItem(item, types[item.typeId]!, worn.length),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  AppStrings.wearBest,
                  style: GameButtonStyle.gold,
                  isSmall: true,
                  width: 210,
                  onPressed: _wearBest,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  item == null ? AppStrings.chooseGear(_slot) : _swapLabel,
                  style: GameButtonStyle.teal,
                  width: 140,
                  onPressed: () =>
                      unawaited(showGearPicker(context, widget.heroId, _slot)),
                ),
                if (item != null) ...[
                  const SizedBox(width: 12),
                  _EnhanceButton(item),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const _swapLabel = AppStrings.swapGear;
}

class _NothingWorn extends StatelessWidget {
  const _NothingWorn();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(AppStrings.wearNothing, style: AppTextStyles.display(22)),
      const SizedBox(height: 4),
      const Text(AppStrings.gearSource),
    ],
  );
}

class _WornItem extends StatelessWidget {
  const _WornItem(this.item, this.type, this.wornCount);

  final GearItem item;
  final GearType type;
  final int wornCount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text(type.name, style: AppTextStyles.display(23))),
          Text(
            AppStrings.gearQuality(type.quality),
            style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
      Text(
        '${AppStrings.gearPower(type.slot, type.powerAt(item.level))}'
        ' · ${AppStrings.enhanced(item.level)}',
      ),
      Text(
        type.slot == GearSlot.boots
            ? AppStrings.bootsNote
            : AppStrings.wornCount(wornCount),
        style: AppTextStyles.body.copyWith(
          fontSize: 15,
          color: AppColors.textMuted,
        ),
      ),
    ],
  );
}

class _EnhanceButton extends ConsumerWidget {
  const _EnhanceButton(this.item);

  final GearItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final economy = ref.watch(heroEconomyProvider);
    final cost = economy.enhanceCost(item);
    // Cường hóa giày không tăng gì nên không cho phí vàng.
    if (economy.gearTypes[item.typeId]!.slot == GearSlot.boots) {
      return const SizedBox.shrink();
    }
    return GameButton(
      AppStrings.enhance,
      subtitle: cost == null
          ? AppStrings.enhanceMax
          : AppStrings.goldCost(formatCompact(cost[GameResource.gold])),
      width: 160,
      onPressed: cost == null
          ? null
          : () {
              if (ref.read(heroesControllerProvider).enhance(item.id)) {
                return ref.read(gameAudioProvider).play(SoundEffect.levelUp);
              }
              unawaited(
                showNotEnough(
                  context,
                  cost: cost,
                  wallet: ref.read(walletProvider),
                  sources: resourceSources(context, ref),
                ),
              );
            },
    );
  }
}
