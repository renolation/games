import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/item_tile.dart';
import '../../domain/entities/gear.dart';
import '../../gear_look.dart';

/// Ô của một món trang bị; [item] null là ô trống có dấu cộng.
class GearTile extends StatelessWidget {
  const GearTile({
    required this.item,
    required this.type,
    this.size = 56,
    this.isSelected = false,
    super.key,
  });

  final GearItem? item;
  final GearType? type;
  final double size;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final type = this.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          if (isSelected)
            const BoxShadow(color: AppColors.textSelected, spreadRadius: 3),
        ],
      ),
      child: item == null || type == null
          ? Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xE6312B26),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: AppColors.paperOrnament, width: 3),
              ),
              child: Icon(
                Icons.add_rounded,
                size: size * 0.55,
                color: AppColors.textSelected,
              ),
            )
          : ItemTile(
              icon: gearIcon(type.slot),
              name: type.name,
              quantity: item.level == 0 ? '' : AppStrings.gearLevel(item.level),
              color: gearColor(type.quality),
              size: size,
            ),
    );
  }
}
