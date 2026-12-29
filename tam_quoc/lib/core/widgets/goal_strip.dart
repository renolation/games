import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';

/// Dòng việc đang làm, nằm ngay trên thanh dưới.
class GoalStrip extends StatelessWidget {
  const GoalStrip(this.text, this.progress, {super.key});

  final String text;
  final String progress;

  @override
  Widget build(BuildContext context) => Container(
    height: 30,
    width: double.infinity,
    color: AppColors.chip,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        const GameIconView(GameIcon.scroll, size: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              color: AppColors.paper,
              fontSize: 16,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          progress,
          style: AppTextStyles.body.copyWith(
            color: const Color(0xFFFFB49A),
            fontSize: 16,
            height: 1.2,
          ),
        ),
      ],
    ),
  );
}
