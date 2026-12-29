import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/trait_tag.dart';
import '../../../battle/battle_di.dart';
import '../../recruit_di.dart';

/// Công bố tỉ lệ, luôn xem được trước khi rút.
Future<void> showRecruitRates(BuildContext context) => showGamePopup<void>(
  context,
  title: AppStrings.recruitRatesTitle,
  builder: (_) => const _Rates(),
);

class _Rates extends ConsumerWidget {
  const _Rates();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recruitRulesProvider);
    final recruiter = ref.watch(recruiterProvider);
    final heroes = ref.watch(heroesProvider).values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rarity in Rarity.values)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.paperLine)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 58,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: TraitTag.rarity(rarity),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${AppStrings.rarityCount(recruiter.countOf(rarity))} '
                    '${AppStrings.andOthers(heroes.where((hero) => hero.rarity == rarity).take(4).map((hero) => hero.name).join(', '))}',
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppStrings.percent(formatDecimal(rules.rates[rarity]!)),
                  style: AppTextStyles.display(22, color: AppColors.red),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        for (final rule in [
          AppStrings.recruitPityRule(
            rules.pity,
            recruiter.drawsUntilSsr(ref.watch(recruitProvider)),
          ),
          AppStrings.recruitSameOdds,
          AppStrings.recruitTenOdds,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('• $rule'),
          ),
      ],
    );
  }
}
