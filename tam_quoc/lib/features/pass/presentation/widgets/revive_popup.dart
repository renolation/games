import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../pass_di.dart';

/// Chọn một tướng đang nghỉ để gọi dậy.
///
/// [percent] là phần máu người đó có khi dậy.
Future<String?> chooseFallen(
  BuildContext context,
  WidgetRef ref, {
  required int percent,
}) {
  final run = ref.read(passRunProvider)!;
  final heroes = [
    for (final hero in ref.read(passTroopsProvider))
      if (run.hasFallen(hero.id)) hero.profile,
  ];
  return showGamePopup<String>(
    context,
    title: AppStrings.passReviveWho,
    builder: (context) => Column(
      children: [
        Text(AppStrings.passReviveWith(percent)),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 12,
          children: [
            for (final hero in heroes)
              GameTap(
                label: hero.name,
                onTap: () => Navigator.pop(context, hero.id),
                child: SizedBox(
                  width: 78,
                  child: Column(
                    children: [
                      HeroFace(hero.id, hero.role, hero.faction, size: 58),
                      const SizedBox(height: 6),
                      FittedBox(child: Text(hero.name, maxLines: 1)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
