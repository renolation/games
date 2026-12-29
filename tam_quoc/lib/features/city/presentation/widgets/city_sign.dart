import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/lock_icon.dart';
import '../../../../core/widgets/news_dot.dart';

/// Biển gỗ dựng trước một công trình, mỗi tiếng một dòng.
class CitySign extends StatelessWidget {
  const CitySign(
    this.name, {
    required this.onTap,
    this.isLocked = false,
    this.hasNews = false,
    super.key,
  });

  final String name;
  final VoidCallback onTap;
  final bool isLocked;
  final bool hasNews;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: isLocked ? '$name, ${AppStrings.locked}' : name,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
          decoration: BoxDecoration(
            color: isLocked ? const Color(0xFF4B4B45) : const Color(0xFF7D2A20),
            border: Border.all(color: AppColors.ink, width: 2),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: AppColors.gold,
              width: 1.5,
              strokeAlign: -3,
            ),
          ),
          child: Text(
            name.split(' ').join('\n'),
            textAlign: TextAlign.center,
            style: AppTextStyles.display(
              18,
              color: isLocked ? AppColors.paperEdge : AppColors.textOnDark,
            ).copyWith(height: 1.12),
          ),
        ),
        if (isLocked)
          const Positioned(right: -8, bottom: -6, child: LockIcon(size: 22)),
        if (hasNews && !isLocked)
          const Positioned(right: -6, top: -6, child: NewsDot()),
      ],
    ),
  );
}
