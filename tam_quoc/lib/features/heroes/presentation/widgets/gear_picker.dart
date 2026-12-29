import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../battle/battle_di.dart';
import '../../domain/entities/gear.dart';
import '../../domain/services/outfitter.dart';
import '../../heroes_controller.dart';
import '../../heroes_di.dart';
import 'gear_tile.dart';

/// Chọn món cho một ô, có so với món đang mặc.
Future<void> showGearPicker(
  BuildContext context,
  String heroId,
  GearSlot slot,
) => showGamePopup<void>(
  context,
  title: AppStrings.chooseGear(slot),
  builder: (_) => _GearList(heroId, slot),
);

class _GearList extends ConsumerWidget {
  const _GearList(this.heroId, this.slot);

  final String heroId;
  final GearSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref
        .watch(outfitterProvider)
        .entries(ref.watch(armoryProvider), ref.watch(rosterProvider), slot);
    if (entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(
          '${AppStrings.noGearForSlot}\n${AppStrings.gearSource}',
          textAlign: TextAlign.center,
        ),
      );
    }
    final worn = entries.where((entry) => entry.wearer == heroId).firstOrNull;
    final current = worn?.type.powerAt(worn.item.level) ?? 0;
    return Column(
      children: [
        for (final (index, entry) in entries.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.paperLine)),
            ),
            child: Row(
              children: [
                GearTile(item: entry.item, type: entry.type),
                const SizedBox(width: 10),
                Expanded(child: _GearText(entry, heroId, current)),
                if (entry.wearer == heroId)
                  GameButton(
                    AppStrings.takeOff,
                    style: GameButtonStyle.gold,
                    isSmall: true,
                    width: 84,
                    onPressed: () {
                      ref.read(heroesControllerProvider).unequip(heroId, slot);
                      Navigator.pop(context);
                    },
                  )
                else
                  _maybeCoached(
                    isFirst: index == 0,
                    child: GameButton(
                      AppStrings.wear,
                      style: index == 0
                          ? GameButtonStyle.red
                          : GameButtonStyle.teal,
                      isSmall: true,
                      width: 84,
                      onPressed: () {
                        ref
                            .read(heroesControllerProvider)
                            .equip(heroId, entry.item.id);
                        Navigator.pop(context);
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _maybeCoached({required bool isFirst, required Widget child}) =>
      isFirst ? CoachTarget('gear.wear', child: child) : child;
}

class _GearText extends ConsumerWidget {
  const _GearText(this.entry, this.heroId, this.current);

  final GearEntry entry;
  final String heroId;
  final int current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final power = entry.type.powerAt(entry.item.level);
    final diff = power - current;
    final wearer = entry.wearer;
    final small = AppTextStyles.body.copyWith(
      fontSize: 15,
      height: 1.2,
      color: AppColors.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(entry.type.name),
        Text.rich(
          TextSpan(
            style: small,
            children: [
              TextSpan(text: AppStrings.gearPower(entry.type.slot, power)),
              if (wearer != heroId)
                TextSpan(
                  text: ' ${AppStrings.gearDiff(diff)}',
                  style: TextStyle(
                    color: diff >= 0 ? AppColors.good : AppColors.red,
                  ),
                ),
            ],
          ),
        ),
        if (wearer != null)
          Text(
            wearer == heroId
                ? AppStrings.wearing
                : AppStrings.gearFor(ref.watch(heroesProvider)[wearer]!.name),
            style: small.copyWith(
              color: wearer == heroId ? AppColors.good : AppColors.red,
            ),
          ),
      ],
    );
  }
}
