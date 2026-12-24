import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../domain/entities/tier.dart';

/// Ô vuông hiện một món đang mang, viền theo màu của bậc.
class TierTile extends StatelessWidget {
  const TierTile({
    required this.icon,
    required this.label,
    required this.tier,
    required this.size,
    super.key,
  });

  final Enum icon;
  final String label;
  final Tier tier;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.tiers[tier.index], width: 3),
        ),
        child: GameIcon(icon, size: size * 0.62),
      ),
    );
  }
}
