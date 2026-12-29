import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';
import '../entities/game_resource.dart';
import '../utils/formatters.dart';

/// Số dư một loại tài nguyên ở thanh trên.
class ResourceChip extends StatelessWidget {
  const ResourceChip(this.resource, this.amount, {super.key});

  final GameResource resource;
  final int amount;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${AppStrings.resource(resource)} ${formatCompact(amount)}',
    excludeSemantics: true,
    child: Container(
      height: 24,
      padding: const EdgeInsets.only(left: 2, right: 8),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameIconView(GameIcon.of(resource), size: 22),
          const SizedBox(width: 4),
          Text(
            formatCompact(amount),
            style: AppTextStyles.body.copyWith(
              color: AppColors.paper,
              fontSize: 15,
              height: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}
