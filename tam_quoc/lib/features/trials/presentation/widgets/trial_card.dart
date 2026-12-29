import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/lock_icon.dart';
import '../../../../core/widgets/news_dot.dart';
import '../../../battle/domain/entities/hero_profile.dart';

/// Một mục Thí Luyện. [unlockAt] có giá trị khi chưa mở.
class TrialCard extends StatelessWidget {
  const TrialCard({
    required this.spot,
    required this.title,
    required this.text,
    required this.status,
    required this.button,
    required this.color,
    required this.hero,
    required this.onTap,
    this.unlockAt,
    this.hasNews = false,
    super.key,
  });

  final String spot;
  final String title;
  final String text;
  final String status;
  final String button;
  final Color color;
  final HeroProfile hero;
  final VoidCallback onTap;
  final String? unlockAt;
  final bool hasNews;

  @override
  Widget build(BuildContext context) {
    final isLocked = unlockAt != null;
    return Container(
      constraints: const BoxConstraints(minHeight: 176),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
          colors: [
            isLocked ? const Color(0xFF4B4B45) : color,
            AppColors.deepTeal,
          ],
          stops: const [0, 0.8],
        ),
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.gold, width: 2, strokeAlign: -2),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 8,
            top: 12,
            bottom: 8,
            width: 130,
            child: Opacity(
              opacity: isLocked ? 0.35 : 1,
              child: HeroFigure(hero.id, hero.role, isFlipped: true),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 124),
                  child: Text(
                    title,
                    style: AppTextStyles.display(
                      26,
                      color: AppColors.textOnDark,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 124),
                  child: Text(text, style: _text),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (isLocked) ...[
                      const LockIcon(),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        isLocked ? AppStrings.unlockAt(unlockAt!) : status,
                        style: _text.copyWith(color: AppColors.textSelected),
                      ),
                    ),
                    if (!isLocked)
                      CoachTarget(
                        spot,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GameButton(button, width: 130, onPressed: onTap),
                            if (hasNews)
                              const Positioned(
                                right: -2,
                                top: -4,
                                child: NewsDot(),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static final _text = AppTextStyles.body.copyWith(
    color: AppColors.textOnDark,
    shadows: AppTextStyles.inkOutline,
  );
}
