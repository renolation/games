import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../heroes_controller.dart';
import '../heroes_di.dart';
import 'widgets/gear_tile.dart';

/// Bán trang bị thừa lấy vàng.
class SellGearScreen extends ConsumerStatefulWidget {
  const SellGearScreen({super.key});

  @override
  ConsumerState<SellGearScreen> createState() => _SellGearScreenState();
}

class _SellGearScreenState extends ConsumerState<SellGearScreen> {
  final _picked = <int>{};

  void _sell() {
    if (ref.read(heroesControllerProvider).sell(_picked) > 0) {
      ref.read(gameAudioProvider).play(SoundEffect.reward);
    }
    setState(_picked.clear);
  }

  @override
  Widget build(BuildContext context) {
    final economy = ref.watch(heroEconomyProvider);
    final entries = ref
        .watch(outfitterProvider)
        .sellable(ref.watch(armoryProvider), ref.watch(rosterProvider));
    final gold = entries
        .where((entry) => _picked.contains(entry.item.id))
        .fold(0, (sum, entry) => sum + economy.sellPrice(entry.item));
    final hasAll = _picked.length == entries.length;
    return GameScaffold(
      background: GameBackground.hall,
      header: const ScreenTitleBar(
        AppStrings.sellGear,
        trailing: [
          MoneyChips([GameResource.gold]),
        ],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Column(
          children: [
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.sellPick, style: AppTextStyles.display(21)),
                    Text(
                      AppStrings.sellRule,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: entries.isEmpty
                          ? const Center(child: Text(AppStrings.sellNothing))
                          : GridView.count(
                              padding: EdgeInsets.zero,
                              crossAxisCount: 4,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 0.66,
                              children: [
                                for (final entry in entries)
                                  _pickable(
                                    entry.item.id,
                                    entry.type.name,
                                    economy.sellPrice(entry.item),
                                    GearTile(
                                      item: entry.item,
                                      type: entry.type,
                                      size: 64,
                                      isSelected: _picked.contains(
                                        entry.item.id,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(AppStrings.sellCount(_picked.length)),
                      ),
                      GameTap(
                        onTap: entries.isEmpty
                            ? null
                            : () => setState(() {
                                hasAll
                                    ? _picked.clear()
                                    : _picked.addAll(
                                        entries.map((entry) => entry.item.id),
                                      );
                              }),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            hasAll && entries.isNotEmpty
                                ? AppStrings.pickNone
                                : AppStrings.pickAll,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.teal,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const GameIconView(GameIcon.gold, size: 36),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            child: Text(
                              '+${formatThousands(gold)}',
                              style: AppTextStyles.display(
                                30,
                                color: AppColors.red,
                              ),
                            ),
                          ),
                        ),
                      ),
                      GameButton(
                        AppStrings.sell,
                        width: 140,
                        onPressed: _picked.isEmpty ? null : _sell,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickable(int id, String name, int price, Widget tile) => GameTap(
    onTap: () => setState(() {
      if (!_picked.remove(id)) _picked.add(id);
    }),
    selected: _picked.contains(id),
    label: '$name, ${AppStrings.goldCost('$price')}',
    child: Column(
      children: [
        const SizedBox(height: 4),
        Stack(
          alignment: Alignment.center,
          children: [
            tile,
            if (_picked.contains(id))
              const Icon(Icons.check_rounded, size: 46, color: AppColors.paper),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          child: Text(
            '$name\n${formatThousands(price)}',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontSize: 15, height: 1.15),
          ),
        ),
      ],
    ),
  );
}
