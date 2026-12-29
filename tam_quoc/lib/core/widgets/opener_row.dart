import 'dart:async';

import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../entities/hero_traits.dart';
import 'coach_target.dart';
import 'game_button.dart';
import 'game_popup.dart';
import 'game_tap.dart';
import 'hero_figure.dart';

typedef HeroBadge = ({String id, String name, HeroRole role, Faction faction});

/// Chọn tướng vào trận với đủ nộ.
class OpenerRow extends StatelessWidget {
  const OpenerRow({
    required this.opener,
    required this.team,
    required this.onChosen,
    super.key,
  });

  final HeroBadge? opener;
  final List<HeroBadge> team;
  final ValueChanged<String> onChosen;

  Future<void> _choose(BuildContext context) async {
    final id = await showGamePopup<String>(
      context,
      title: AppStrings.chooseOpener,
      builder: (context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          for (final hero in team)
            GameTap(
              label: hero.name,
              selected: hero.id == opener?.id,
              onTap: () => Navigator.pop(context, hero.id),
              child: SizedBox(
                width: 78,
                child: Column(
                  children: [
                    HeroFace(
                      hero.id,
                      hero.role,
                      hero.faction,
                      size: 58,
                      isSelected: hero.id == opener?.id,
                    ),
                    const SizedBox(height: 6),
                    FittedBox(child: Text(hero.name, maxLines: 1)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (id != null) onChosen(id);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.textBacking,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text.rich(
              TextSpan(
                text: AppStrings.opener,
                children: [
                  TextSpan(
                    text: opener?.name ?? '-',
                    style: const TextStyle(color: AppColors.star),
                  ),
                  const TextSpan(text: AppStrings.openerHint),
                ],
              ),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textOnDark,
                shadows: AppTextStyles.inkOutline,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      CoachTarget(
        'trial.opener',
        child: GameButton(
          AppStrings.change,
          style: GameButtonStyle.teal,
          isSmall: true,
          width: 78,
          onPressed: team.isEmpty ? null : () => unawaited(_choose(context)),
        ),
      ),
    ],
  );
}
