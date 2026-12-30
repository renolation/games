import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../battle/battle_di.dart';
import '../../../heroes/heroes_di.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'purchase_flow.dart';
import 'store_parts.dart';

/// Chọn một tướng do quyền VIP cho: SR trong danh sách tuần, hoặc SSR bất kỳ.
Future<void> chooseVipHero(
  BuildContext context,
  WidgetRef ref, {
  required bool isSsr,
}) async {
  final catalog = ref.read(heroesProvider);
  final heroes = isSsr
      ? catalog.values.where((hero) => hero.rarity == Rarity.ssr)
      : ref.read(storeCatalogProvider).weeklySr.map((id) => catalog[id]!);
  final roster = ref.read(rosterProvider);
  final id = await showGamePopup<String>(
    context,
    title: isSsr ? StoreStrings.chooseSsr : StoreStrings.chooseSr,
    builder: (context) => Column(
      children: [
        const StoreNote(StoreStrings.chooseHint),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final hero in heroes)
              SizedBox(
                width: 92,
                child: GameTap(
                  label: roster.owns(hero.id)
                      ? '${hero.name}, ${StoreStrings.chooseOwned}'
                      : hero.name,
                  onTap: () async {
                    // Lượt chọn hiếm, chạm nhầm không được mất.
                    final isSure = await _confirm(
                      context,
                      hero.name,
                      isSsr: isSsr,
                      isOwned: roster.owns(hero.id),
                    );
                    if (isSure && context.mounted) {
                      Navigator.pop(context, hero.id);
                    }
                  },
                  child: Column(
                    children: [
                      HeroCard(
                        heroId: hero.id,
                        name: hero.name,
                        faction: hero.faction,
                        role: hero.role,
                        rarity: hero.rarity,
                        height: 124,
                      ),
                      Text(
                        roster.owns(hero.id) ? StoreStrings.chooseOwned : '',
                        style: AppTextStyles.body.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
  if (id == null || !context.mounted) return;
  final controller = ref.read(storeControllerProvider);
  showClaimed(
    context,
    ref,
    isSsr ? controller.chooseSsr(id) : controller.chooseSr(id),
  );
}

Future<bool> _confirm(
  BuildContext context,
  String name, {
  required bool isSsr,
  required bool isOwned,
}) async =>
    await showGamePopup<bool>(
      context,
      title: name,
      builder: (_) => Text(
        StoreStrings.chooseSure(name, isSsr: isSsr, isOwned: isOwned),
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(fontSize: 19),
      ),
      actions: (context) => [
        GameButton(
          StoreStrings.chooseAgain,
          style: GameButtonStyle.teal,
          width: 130,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          StoreStrings.chooseYes,
          width: 130,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ) ??
    false;
