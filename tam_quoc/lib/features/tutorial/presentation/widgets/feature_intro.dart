import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_audio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/core_di.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/settings/game_settings.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/ribbon_banner.dart';

/// Giới thiệu một tính năng vừa mở, trước khi chỉ cách dùng.
Future<void> showFeatureIntro(
  BuildContext context,
  ({String icon, String name, String text}) feature,
) {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(gameAudioProvider).play(SoundEffect.levelUp);
  container.read(hapticsProvider)();
  return showGeneralDialog<void>(
    context: context,
    barrierColor: const Color(0xD60A0E10),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => SafeArea(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const RibbonBanner(AppStrings.newFeature),
            Container(
              width: 128,
              height: 128,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.teal,
                border: Border.all(color: AppColors.gold, width: 4),
                boxShadow: const [
                  BoxShadow(color: Color(0x99F0C36A), blurRadius: 30),
                ],
              ),
              child: GameIconView(
                GameIcon.values.byName(feature.icon),
                size: 76,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              feature.name,
              style: AppTextStyles.display(36, color: AppColors.textOnDark),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 6, 40, 26),
              child: Text(
                feature.text,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textOnDark,
                  fontSize: 19,
                ),
              ),
            ),
            GameButton(
              AppStrings.goSee,
              width: 180,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    ),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
