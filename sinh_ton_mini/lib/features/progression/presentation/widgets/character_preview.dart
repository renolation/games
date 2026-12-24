import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/entities/skin.dart';

/// Hình lớn, tên, điểm mạnh và điểm yếu của một nhân vật, kể cả khi còn khóa.
class CharacterPreview extends StatelessWidget {
  const CharacterPreview({required this.skin, super.key});

  final Skin skin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 284),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(skin.characterAsset, width: 176, height: 184),
          const SizedBox(height: 4),
          ScreenTitle(
            AppStrings.skinName(skin.id),
            color: AppColors.text,
            fontSize: 24,
          ),
          Text(
            AppStrings.skinStrength(skin.id),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.plus, fontSize: 15),
          ),
          Text(
            AppStrings.skinWeakness(skin.id),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.minus, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
