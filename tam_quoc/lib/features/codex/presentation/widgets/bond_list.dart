import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../battle/battle_di.dart';
import '../../../battle/domain/entities/stat_boost.dart';
import '../../../heroes/heroes_di.dart';
import '../../codex_di.dart';
import '../../domain/entities/codex_rules.dart';
import '../codex_labels.dart';

/// Các duyên: đang bật trước, rồi tới duyên còn thiếu ít người nhất.
class BondList extends ConsumerWidget {
  const BondList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(codexRulesProvider);
    final levels = ref.watch(bondLevelsProvider);
    final roster = ref.watch(rosterProvider);
    int missing(HeroBond bond) =>
        bond.heroIds.where((id) => !roster.owns(id)).length;
    final order = {for (final (i, bond) in rules.bonds.indexed) bond.id: i};
    final bonds = [...rules.bonds]
      ..sort((a, b) {
        final byMissing = missing(a) - missing(b);
        return byMissing != 0 ? byMissing : order[a.id]! - order[b.id]!;
      });
    return Column(
      children: [
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 13, 24, 13),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.bondCount(
                    levels.values.where((level) => level > 0).length,
                    rules.bonds.length,
                  ),
                ),
              ),
              Text(
                boostText(ref.watch(codexBoostProvider(null))),
                style: AppTextStyles.body.copyWith(color: AppColors.good),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: PaperPanel(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Text(
                  AppStrings.bondHint,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 15,
                  ),
                ),
                for (final bond in bonds)
                  _BondRow(bond, levels[bond.id]!, missing(bond)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BondRow extends ConsumerWidget {
  const _BondRow(this.bond, this.level, this.missing);

  final HeroBond bond;
  final int level;
  final int missing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    final roster = ref.watch(rosterProvider);
    final rules = ref.watch(codexRulesProvider);
    final percent = rules.bondPercents[level == 0 ? 0 : level - 1];
    final stars = level > 0 && level < rules.maxBondLevel
        ? rules.bondStars[level]
        : null;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x80A8894F))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(bond.name, style: AppTextStyles.display(21)),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                level == 0
                    ? AppStrings.bondMissing(missing)
                    : AppStrings.bondLevel(level),
                style: AppTextStyles.body.copyWith(
                  color: level == 0 ? AppColors.textMuted : AppColors.good,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final id in bond.heroIds)
                if (heroes[id] case final hero?)
                  GameTap(
                    onTap: () => unawaited(
                      Navigator.pushNamed(
                        context,
                        AppRoutes.codexHero,
                        arguments: id,
                      ),
                    ),
                    label: roster.owns(id)
                        ? hero.name
                        : '${hero.name}, ${AppStrings.notOwned}',
                    child: SizedBox(
                      width: 60,
                      child: Column(
                        children: [
                          Opacity(
                            opacity: roster.owns(id) ? 1 : 0.35,
                            child: HeroFace(
                              id,
                              hero.role,
                              hero.faction,
                              size: 46,
                            ),
                          ),
                          SizedBox(
                            height: 18,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(hero.name, maxLines: 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(bondTarget(bond), textAlign: TextAlign.end),
                    Text(
                      boostText(StatBoost.of(bond.stat, percent)),
                      textAlign: TextAlign.end,
                    ),
                    if (stars != null)
                      Text(
                        AppStrings.bondNext(stars),
                        textAlign: TextAlign.end,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 14,
                          height: 1.1,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
