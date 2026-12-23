import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/player_level.dart';
import '../../domain/entities/skin.dart';

/// Level, thanh XP và skin kế tiếp sẽ mở.
class PlayerLevelBar extends StatelessWidget {
  const PlayerLevelBar({
    required this.level,
    required this.nextSkin,
    super.key,
  });

  final PlayerLevel level;

  /// null khi đã mở hết skin.
  final Skin? nextSkin;

  @override
  Widget build(BuildContext context) {
    final nextSkin = this.nextSkin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.playerLevel(level.level),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              AppStrings.playerXp(
                formatThousands(level.xp),
                formatThousands(level.xpNeeded),
              ),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: level.progress,
          minHeight: 12,
          color: AppColors.xp,
          backgroundColor: AppColors.card,
          borderRadius: BorderRadius.circular(6),
        ),
        const SizedBox(height: 8),
        Text(
          nextSkin == null
              ? AppStrings.allSkinsUnlocked
              : AppStrings.nextSkin(
                  nextSkin.unlockLevel,
                  AppStrings.skinName(nextSkin.id),
                ),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      ],
    );
  }
}
