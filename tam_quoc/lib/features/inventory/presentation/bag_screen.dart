import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/reward.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../heroes/gear_look.dart';
import '../../heroes/heroes_di.dart';
import '../inventory_controller.dart';
import '../inventory_di.dart';
import 'widgets/shard_list.dart';
import 'widgets/use_popups.dart';

enum _BagTab { all, items, shards, gear }

/// Một món trong túi, kèm lời mô tả và việc làm được với nó.
typedef _Entry = ({
  String id,
  TileData tile,
  String text,
  String? source,
  String? action,
  VoidCallback? onAction,
});

/// Túi Đồ.
class BagScreen extends ConsumerStatefulWidget {
  const BagScreen({super.key});

  @override
  ConsumerState<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends ConsumerState<BagScreen> {
  _BagTab _tab = _BagTab.all;
  String? _selected;

  List<_Entry> _items() {
    final toTiles = ref.watch(rewardTilesProvider);
    final rules = ref.watch(chestRulesProvider);
    final bag = ref.watch(bagProvider);
    return [
      for (final kind in ItemKind.values)
        if (bag.countOf(kind) case final count when count > 0)
          (
            id: kind.name,
            tile: toTiles(Reward(items: {kind: count})).single,
            text: AppStrings.itemText(
              kind,
              gearChance: rules.chests.containsKey(kind)
                  ? rules.gearChance(kind)
                  : 0,
            ),
            source: AppStrings.itemSource(kind),
            action: kind == ItemKind.blueprint ? null : AppStrings.use,
            onAction: switch (kind) {
              ItemKind.blueprint => null,
              ItemKind.ssrShard => () => unawaited(showSsrPicker(context)),
              _ => () => unawaited(showUseChest(context, kind)),
            },
          ),
      for (final MapEntry(key: resource, value: amount)
          in ref.watch(walletProvider).entries)
        if (amount > 0)
          (
            id: resource.name,
            tile: (
              icon: ItemTile.resource(resource, amount).icon,
              imagePath: null,
              name: AppStrings.resource(resource),
              quantity: ItemTile.resource(resource, amount).quantity,
              color: ItemTile.resourceColors[resource]!,
            ),
            text: AppStrings.resourceText(resource),
            source: AppStrings.resourceSource(resource),
            action: null,
            onAction: null,
          ),
    ];
  }

  List<_Entry> _shards() {
    final heroes = ref.watch(heroesProvider);
    return [
      for (final pile in ref.watch(shardPilesProvider))
        (
          id: 'shard.${pile.heroId}',
          tile: ref
              .watch(rewardTilesProvider)(
                Reward(shards: {pile.heroId: pile.count}),
              )
              .single,
          text:
              '${AppStrings.shardCount(pile.count, pile.need)} · '
              '${AppStrings.rarity(heroes[pile.heroId]!.rarity)}',
          source: null,
          action: pile.count >= pile.need ? AppStrings.merge : null,
          onAction: pile.count >= pile.need
              ? () => mergeShards(context, ref, pile.heroId)
              : null,
        ),
    ];
  }

  List<_Entry> _gear() {
    final heroes = ref.watch(heroesProvider);
    return [
      for (final (:item, :type, :wearer)
          in ref
              .watch(outfitterProvider)
              .entries(ref.watch(armoryProvider), ref.watch(rosterProvider)))
        (
          id: 'gear.${item.id}',
          tile: (
            icon: gearIcon(type.slot),
            imagePath: null,
            name: type.name,
            quantity: item.level == 0 ? '' : AppStrings.gearLevel(item.level),
            color: gearColor(type.quality),
          ),
          text:
              '${AppStrings.gearQuality(type.quality)} · '
              '${AppStrings.gearPower(type.slot, type.powerAt(item.level))}'
              '${wearer == null ? '' : '\n${AppStrings.gearFor(heroes[wearer]!.name)}'}',
          source: null,
          action: AppStrings.sellGear,
          onAction: () =>
              unawaited(Navigator.pushNamed(context, AppRoutes.sellGear)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final entries = switch (_tab) {
      _BagTab.all => [..._items(), ..._shards(), ..._gear()],
      _BagTab.items => _items(),
      _BagTab.shards => const <_Entry>[],
      _BagTab.gear => _gear(),
    };
    final selected =
        entries.where((entry) => entry.id == _selected).firstOrNull ??
        entries.firstOrNull;
    return GameScaffold(
      background: GameBackground.hall,
      header: const ScreenTitleBar(AppStrings.bag, trailing: [MoneyChips()]),
      bottom: const HomeTabBar(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        child: Column(
          children: [
            PaperTabs(
              labels: AppStrings.bagTabs,
              current: _tab.index,
              onSelected: (index) =>
                  setState(() => _tab = _BagTab.values[index]),
            ),
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                child: _tab == _BagTab.shards
                    ? const ShardList()
                    : entries.isEmpty
                    ? const Center(child: Text(AppStrings.bagEmpty))
                    : GridView.count(
                        // Chừa chỗ cho viền đỏ của ô đang chọn.
                        padding: const EdgeInsets.all(3),
                        crossAxisCount: 5,
                        mainAxisSpacing: 9,
                        crossAxisSpacing: 9,
                        children: [
                          for (final entry in entries)
                            _Cell(
                              entry,
                              isSelected: entry.id == selected?.id,
                              onTap: () => setState(() => _selected = entry.id),
                            ),
                        ],
                      ),
              ),
            ),
            if (_tab != _BagTab.shards && selected != null) ...[
              const SizedBox(height: 8),
              _Detail(selected),
            ],
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.entry, {required this.isSelected, required this.onTap});

  final _Entry entry;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isSelected,
    label: '${entry.tile.name} ${entry.tile.quantity}'.trimRight(),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          if (isSelected)
            const BoxShadow(color: AppColors.red, spreadRadius: 3),
        ],
      ),
      child: FittedBox(child: ItemTile.data(entry.tile, size: 60)),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.entry);

  final _Entry entry;

  @override
  Widget build(BuildContext context) => PaperPanel(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    child: Column(
      children: [
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ItemTile.data(entry.tile, size: 60),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 262,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.tile.name, style: AppTextStyles.display(21)),
                        Text(
                          entry.text,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 16.5,
                            height: 1.25,
                          ),
                        ),
                        if (entry.source case final source?)
                          Text.rich(
                            TextSpan(
                              style: AppTextStyles.body.copyWith(
                                fontSize: 16.5,
                                height: 1.25,
                              ),
                              children: [
                                const TextSpan(
                                  text: AppStrings.sourceLabel,
                                  style: TextStyle(color: AppColors.red),
                                ),
                                TextSpan(text: source),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 52,
          child: entry.action == null
              ? null
              : Center(
                  child: CoachTarget(
                    'bag.use',
                    child: GameButton(
                      entry.action!,
                      width: 160,
                      onPressed: entry.onAction,
                    ),
                  ),
                ),
        ),
      ],
    ),
  );
}
