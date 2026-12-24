import 'package:material_ui/material_ui.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_strings.dart';
import '../../../../../core/widgets/game_icon.dart';
import '../../../domain/balance.dart';
import '../../../domain/entities/loadout.dart';
import '../../../domain/entities/weapon.dart';
import '../loadout_text.dart';

/// Sáu ô vũ khí: bấm để ghép, giữ lâu để bán.
class WeaponSlots extends StatelessWidget {
  const WeaponSlots({
    required this.loadout,
    required this.onMerge,
    required this.onSell,
    super.key,
  });

  final Loadout loadout;
  final void Function(int index) onMerge;
  final void Function(int index) onSell;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        for (var i = 0; i < Balance.weaponSlots; i++)
          Expanded(
            child: i < loadout.weapons.length
                ? _Slot(
                    weapon: loadout.weapons[i],
                    canMerge: loadout.mergeAt(i) != null,
                    onTap: () => onMerge(i),
                    onLongPress: () => onSell(i),
                  )
                : const _EmptySlot(),
          ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.weapon,
    required this.canMerge,
    required this.onTap,
    required this.onLongPress,
  });

  final Weapon weapon;
  final bool canMerge;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final color = canMerge
        ? AppColors.videoBorder
        : AppColors.tiers[weapon.tier.index];
    return Semantics(
      button: true,
      label: weapon.nameWithTier,
      child: Column(
        children: [
          SizedBox(
            height: 54,
            width: double.infinity,
            child: Material(
              color: AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: color, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: Center(child: GameIcon(weapon.type, size: 34)),
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              canMerge ? AppStrings.merge : AppStrings.tier(weapon.tier.index),
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.emptySlot,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line, width: 2),
        ),
      ),
    );
  }
}
