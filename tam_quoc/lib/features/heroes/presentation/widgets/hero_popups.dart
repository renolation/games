import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../domain/entities/roster_hero.dart';

/// Một chiêu trong màn chi tiết tướng. [unlocksAt] là mức đột phá cần có.
typedef SkillEntry = ({
  GameIcon icon,
  String name,
  String kind,
  String text,
  bool isUnlocked,
});

List<SkillEntry> heroSkills(RosterHero hero) {
  final HeroProfile(:basicText, :ultimate, :passives) = hero.profile;
  // Nội tại thứ nhất mở ở đột phá 1, thứ hai ở đột phá 3.
  const unlocks = [1, 3];
  return [
    (
      icon: GameIcon.weapon,
      name: AppStrings.basicAttack,
      kind: AppStrings.basicAttack,
      text: basicText,
      isUnlocked: true,
    ),
    (
      icon: GameIcon.ember,
      name: ultimate.name,
      kind: AppStrings.ultimate,
      text: ultimate.text,
      isUnlocked: true,
    ),
    for (final (index, passive) in passives.indexed)
      (
        icon: index == 0 ? GameIcon.fan : GameIcon.drum,
        name: passive.name,
        kind:
            '${AppStrings.passive} · ${AppStrings.unlockedAt(unlocks[index])}',
        text: passive.text,
        isUnlocked: hero.owned.breakthrough >= unlocks[index],
      ),
  ];
}

Future<void> showSkill(BuildContext context, SkillEntry skill) =>
    showGamePopup<void>(
      context,
      title: AppStrings.skill,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.teal,
                  border: Border.all(color: AppColors.gold, width: 3),
                ),
                child: Center(child: GameIconView(skill.icon, size: 42)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(skill.name, style: AppTextStyles.display(24)),
                    Text(
                      skill.kind,
                      style: AppTextStyles.body.copyWith(color: AppColors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(skill.text, style: AppTextStyles.body),
        ],
      ),
    );

/// Vòng khắc phe và mức cộng khi xếp cùng phe.
Future<void> showFactionRules(BuildContext context) => showGamePopup<void>(
  context,
  title: AppStrings.factionRules,
  builder: (_) => Column(
    children: [
      const Text(AppStrings.factionRulesIntro, textAlign: TextAlign.center),
      const SizedBox(height: 10),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(AppStrings.factionCycle, style: AppTextStyles.display(22)),
      ),
      const SizedBox(height: 4),
      const Text(AppStrings.factionPair),
      const SizedBox(height: 16),
      Text(AppStrings.sameFactionTitle, style: AppTextStyles.display(20)),
      const Text(AppStrings.attackAndHealth),
      const SizedBox(height: 6),
      for (final (team, bonus) in AppStrings.sameFactionRows)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.paperOrnament)),
          ),
          child: Row(
            children: [
              Expanded(child: Text(team)),
              Text(bonus, style: AppTextStyles.display(18)),
            ],
          ),
        ),
    ],
  ),
);
