import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/skin.dart';

/// Một ô trong lưới Kho skin.
class SkinTile extends StatelessWidget {
  const SkinTile({
    required this.skin,
    required this.isUnlocked,
    required this.isInUse,
    required this.isPreviewed,
    required this.onTap,
    super.key,
  });

  final Skin skin;
  final bool isUnlocked;
  final bool isInUse;
  final bool isPreviewed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isPreviewed,
      label: AppStrings.skinName(skin.id),
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isInUse
                ? AppColors.primary
                : isPreviewed
                ? AppColors.text
                : AppColors.border,
            width: 3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 98,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Opacity(
                          opacity: isUnlocked ? 1 : 0.4,
                          child: Image.asset(skin.characterAsset),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isInUse
                              ? AppStrings.skinSelected
                              : AppStrings.playerLevel(skin.unlockLevel),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isUnlocked)
                  const Positioned(
                    top: 6,
                    right: 6,
                    child: Icon(
                      Icons.lock_rounded,
                      size: 18,
                      color: AppColors.text,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
