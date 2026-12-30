import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/store_strings.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../battle/battle_di.dart';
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
                  label: hero.name,
                  onTap: () => Navigator.pop(context, hero.id),
                  child: HeroCard(
                    heroId: hero.id,
                    name: hero.name,
                    faction: hero.faction,
                    role: hero.role,
                    rarity: hero.rarity,
                    height: 124,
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
