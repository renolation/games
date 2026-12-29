import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../entities/hero_traits.dart';
import 'game_tap.dart';

/// Hàng nút tròn lọc theo phe; null là hiện tất cả.
class FactionFilter extends StatelessWidget {
  const FactionFilter({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Faction? selected;
  final ValueChanged<Faction?> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final faction in [null, ...Faction.values])
        GameTap(
          onTap: () => onSelected(faction),
          selected: faction == selected,
          label: AppStrings.filterBy(_nameOf(faction)),
          child: SizedBox(
            width: 38,
            height: 44,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: faction == null
                      ? const Color(0xFF4B4B45)
                      : AppColors.faction(faction),
                  border: Border.all(
                    color: faction == selected
                        ? AppColors.textSelected
                        : AppColors.ink,
                    width: faction == selected ? 3 : 2,
                  ),
                ),
                child: Text(
                  _nameOf(faction),
                  textScaler: TextScaler.noScaling,
                  style: AppTextStyles.body.copyWith(
                    color: const Color(0xFFFFFFFF),
                    fontSize: 14,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  static String _nameOf(Faction? faction) =>
      faction == null ? AppStrings.allFactions : AppStrings.faction(faction);
}
