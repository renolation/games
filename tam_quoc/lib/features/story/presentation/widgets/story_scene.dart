import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_scaffold.dart';
import '../../../../core/widgets/game_tap.dart';

/// Nền tối dần xuống chân màn, để chữ và khung giấy nổi lên.
class StoryScene extends StatelessWidget {
  const StoryScene({required this.background, required this.child, super.key});

  final GameBackground background;
  final Widget child;

  @override
  Widget build(BuildContext context) => GameScaffold(
    background: background,
    shade: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x40140E08), Color(0xB3140E08)],
      ),
    ),
    body: child,
  );
}

class StorySkip extends StatelessWidget {
  const StorySkip({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    child: SizedBox(
      width: 100,
      height: 48,
      child: Center(
        child: Text(
          AppStrings.skip,
          style: AppTextStyles.body.copyWith(
            color: AppColors.textOnDark,
            fontSize: 19,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.textOnDark,
          ),
        ),
      ),
    ),
  );
}

/// Chữ trên nền cảnh, có viền mực để đọc được ở mọi chỗ sáng tối.
TextStyle storyTitle(double size) => AppTextStyles.display(
  size,
  color: AppColors.star,
).copyWith(shadows: AppTextStyles.inkOutline);
