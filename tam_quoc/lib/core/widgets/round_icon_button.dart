import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';
import 'game_tap.dart';
import 'news_dot.dart';

/// Nút tròn có biểu tượng và tên bên dưới, xếp dọc hai mép màn hình.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.hasNews = false,
    super.key,
  });

  final GameIcon icon;
  final String label;
  final VoidCallback? onPressed;
  final bool hasNews;

  @override
  Widget build(BuildContext context) {
    return GameTap(
      onTap: onPressed,
      label: hasNews ? '$label, ${AppStrings.hasNews}' : label,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink, width: 2),
                    gradient: const RadialGradient(
                      colors: [AppColors.tealLine, AppColors.deepTeal],
                    ),
                  ),
                  foregroundDecoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.gold,
                      width: 2,
                      strokeAlign: -2,
                    ),
                  ),
                  child: GameIconView(icon, size: 30),
                ),
                if (hasNews)
                  const Positioned(right: -2, top: -2, child: NewsDot()),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: const Color(0xFFFFFFFF),
                fontSize: 14,
                height: 1.05,
                shadows: AppTextStyles.inkOutline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
