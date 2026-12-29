import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/entities/reward.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/resource_sources.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../heroes/domain/entities/gear.dart';
import '../../heroes/gear_look.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../camp_di.dart';
import '../domain/entities/camp.dart';

/// Lò Rèn: đổi tinh hỏa, bản vẽ và vàng lấy đúng món mình cần.
class ForgeScreen extends ConsumerStatefulWidget {
  const ForgeScreen({super.key});

  @override
  ConsumerState<ForgeScreen> createState() => _ForgeScreenState();
}

class _ForgeScreenState extends ConsumerState<ForgeScreen> {
  GearSlot _slot = GearSlot.weapon;
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final types = [
      for (final type in ref.watch(heroEconomyProvider).gearTypes.values)
        if (type.slot == _slot) type,
    ];
    final level = ref.watch(campProvider).levelOf(Building.forge);
    final forgeLevels = ref.watch(campRulesProvider).forgeLevels;
    bool isOpen(GearType type) => level >= forgeLevels[type.quality.index];
    return GameScaffold(
      background: GameBackground.room,
      shade: const BoxDecoration(color: Color(0x4D3A1408)),
      header: ScreenTitleBar(
        AppStrings.building(Building.forge.name),
        trailing: const [
          MoneyChips([GameResource.ember, GameResource.gold]),
        ],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            PaperTabs(
              labels: [
                for (final slot in GearSlot.values) AppStrings.gearSlot(slot),
              ],
              current: _slot.index,
              onSelected: (tab) => setState(() {
                _slot = GearSlot.values[tab];
              }),
            ),
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 6,
                    mainAxisExtent: 104,
                  ),
                  itemCount: types.length,
                  itemBuilder: (_, index) => CoachTarget(
                    'forge.$index',
                    child: _TypeCard(
                      types[index],
                      isSelected: index == _index,
                      isOpen: isOpen(types[index]),
                      onTap: () => setState(() => _index = index),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _Recipe(types[_index], level: level, isOpen: isOpen(types[_index])),
          ],
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard(
    this.type, {
    required this.isSelected,
    required this.isOpen,
    required this.onTap,
  });

  final GearType type;
  final bool isSelected;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isSelected,
    label: '${type.name}, ${AppStrings.gearQuality(type.quality)}',
    child: Opacity(
      opacity: isOpen ? 1 : 0.55,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: isSelected ? AppColors.red : const Color(0x00000000),
            ),
            child: ItemTile(
              icon: gearIcon(type.slot),
              name: type.name,
              quantity: '',
              color: gearColor(type.quality),
              size: 64,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(type.name, style: AppTextStyles.body),
          ),
        ],
      ),
    ),
  );
}

class _Recipe extends ConsumerWidget {
  const _Recipe(this.type, {required this.level, required this.isOpen});

  final GearType type;
  final int level;
  final bool isOpen;

  void _forge(BuildContext context, WidgetRef ref) {
    switch (ref.read(campControllerProvider).forge(type)) {
      case ForgeResult.done:
        ref.read(gameAudioProvider).play(SoundEffect.levelUp);
        showGameToast(context, AppStrings.forged(type.name));
      case ForgeResult.noBlueprints:
        showGameToast(context, AppStrings.needBlueprints);
      case ForgeResult.notEnough:
        unawaited(
          showNotEnough(
            context,
            cost: CampController.costOf(type),
            wallet: ref.read(walletProvider),
            sources: resourceSources(context, ref),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final blueprints = ref.watch(bagProvider).countOf(ItemKind.blueprint);
    final needed = ref.watch(campRulesProvider).forgeLevels[type.quality.index];
    final muted = AppTextStyles.body.copyWith(color: AppColors.textMuted);
    ItemTile of(GameResource resource, int amount) => ItemTile(
      icon: ItemTile.resource(resource, 0).icon,
      name: AppStrings.resource(resource),
      quantity: '${formatCompact(wallet[resource])}/${formatCompact(amount)}',
      color: ItemTile.resourceColors[resource]!,
      size: 62,
    );
    return PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(type.name, style: AppTextStyles.display(25)),
              ),
              Text(AppStrings.gearQuality(type.quality), style: muted),
            ],
          ),
          Text(
            AppStrings.gearPower(type.slot, type.power),
            style: AppTextStyles.body.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              of(GameResource.ember, type.ember),
              const SizedBox(width: 12),
              ItemTile(
                icon: ItemLook.iconOf(ItemKind.blueprint),
                name: AppStrings.item(ItemKind.blueprint),
                quantity: '$blueprints/${type.blueprints}',
                color: ItemLook.colorOf(ItemKind.blueprint),
                size: 62,
              ),
              const SizedBox(width: 12),
              of(GameResource.gold, type.gold),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isOpen
                ? AppStrings.forgeHint
                : AppStrings.forgeLocked(
                    AppStrings.gearQuality(type.quality),
                    needed,
                    level,
                  ),
            style: muted,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GameButton(
                AppStrings.forgeUpgrade,
                style: GameButtonStyle.teal,
                width: 140,
                onPressed: () => unawaited(
                  Navigator.pushNamed(
                    context,
                    AppRoutes.building,
                    arguments: Building.forge,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              CoachTarget(
                'forge.go',
                child: GameButton(
                  AppStrings.forge,
                  width: 160,
                  onPressed: isOpen ? () => _forge(context, ref) : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
