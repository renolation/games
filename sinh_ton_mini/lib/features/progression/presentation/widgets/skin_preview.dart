import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/entities/skin.dart';

/// Xem trước nhân vật và đạn của một skin, kể cả khi còn khóa.
class SkinPreview extends StatelessWidget {
  const SkinPreview({required this.skin, super.key});

  final Skin skin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: Row(
              children: [
                Expanded(flex: 3, child: Image.asset(skin.characterAsset)),
                Expanded(
                  flex: 2,
                  child: Image.asset(skin.bulletAsset, height: 64),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ScreenTitle(
            AppStrings.skinName(skin.id),
            color: AppColors.text,
            fontSize: 24,
          ),
          Text(
            AppStrings.skinBullet(skin.id),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
