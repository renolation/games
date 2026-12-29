import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../entities/hero_traits.dart';

/// Nhãn nhỏ có chữ cho phe và bậc hiếm, để không chỉ dựa vào màu.
class TraitTag extends StatelessWidget {
  TraitTag.faction(Faction faction, {super.key})
    : label = AppStrings.faction(faction),
      color = AppColors.faction(faction);

  TraitTag.rarity(Rarity rarity, {super.key})
    : label = AppStrings.rarity(rarity),
      color = AppColors.rarity(rarity);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 26),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: AppColors.ink, width: 1.5),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: AppTextStyles.body.copyWith(
        color: const Color(0xFFFFFFFF),
        fontSize: 14,
        height: 1.2,
      ),
    ),
  );
}
