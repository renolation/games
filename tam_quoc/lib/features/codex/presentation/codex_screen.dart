import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/faction_filter.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/stat_boost.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../codex_di.dart';
import 'codex_labels.dart';
import 'widgets/bond_list.dart';

/// Đồ Giám: 70 tướng theo phe, và các duyên.
class CodexScreen extends ConsumerStatefulWidget {
  const CodexScreen({super.key});

  @override
  ConsumerState<CodexScreen> createState() => _CodexScreenState();
}

class _CodexScreenState extends ConsumerState<CodexScreen> {
  bool _showsBonds = false;
  Faction? _faction;

  void _claimAll() {
    final reward = ref
        .read(codexControllerProvider)
        .claim(ref.read(waitingGiftsProvider));
    if (reward.isEmpty) return;
    unawaited(
      showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heroes = ref.watch(heroesProvider);
    final owned = heroes.keys.where(ref.watch(rosterProvider).owns).length;
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.codex, trailing: [MoneyChips()]),
      bottom: BackFooter(
        actions: [
          if (ref.watch(waitingGiftsProvider).isNotEmpty)
            CoachTarget(
              'codex.claim',
              child: GameButton(
                AppStrings.claimAll,
                width: 150,
                onPressed: _claimAll,
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: Column(
          children: [
            PaperTabs(
              spot: 'codex.tab',
              labels: [
                AppStrings.codexCollection(owned, heroes.length),
                AppStrings.bonds,
              ],
              current: _showsBonds ? 1 : 0,
              onSelected: (index) => setState(() => _showsBonds = index == 1),
            ),
            Expanded(
              child: _showsBonds
                  ? const BondList()
                  : _Collection(
                      faction: _faction,
                      onFaction: (faction) =>
                          setState(() => _faction = faction),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Collection extends ConsumerWidget {
  const _Collection({required this.faction, required this.onFaction});

  final Faction? faction;
  final ValueChanged<Faction?> onFaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(rosterProvider);
    final waiting = ref.watch(waitingGiftsProvider);
    final heroes =
        ref
            .watch(heroesProvider)
            .values
            .where((it) => faction == null || it.faction == faction)
            .toList()
          ..sort((a, b) {
            final byOwned =
                (roster.owns(b.id) ? 1 : 0) - (roster.owns(a.id) ? 1 : 0);
            return byOwned != 0
                ? byOwned
                : a.rarity.index.compareTo(b.rarity.index);
          });
    return Column(
      children: [
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 13, 24, 13),
          child: _Summary(faction),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: PaperPanel(
            padding: const EdgeInsets.all(11),
            child: GridView.count(
              padding: EdgeInsets.zero,
              crossAxisCount: 4,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 0.61,
              children: [
                for (final hero in heroes)
                  GameTap(
                    onTap: () => unawaited(
                      Navigator.pushNamed(
                        context,
                        AppRoutes.codexHero,
                        arguments: hero.id,
                      ),
                    ),
                    label: roster.owns(hero.id)
                        ? hero.name
                        : '${hero.name}, ${AppStrings.notOwned}',
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        HeroCard(
                          heroId: hero.id,
                          name: hero.name,
                          faction: hero.faction,
                          role: hero.role,
                          rarity: hero.rarity,
                          isDimmed: !roster.owns(hero.id),
                        ),
                        if (waiting.contains(hero.id))
                          const Positioned(right: 3, top: 3, child: NewsDot()),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FactionFilter(selected: faction, onSelected: onFaction),
      ],
    );
  }
}

/// Tiến độ của phe đang xem, hoặc tổng phần cộng khi xem cả bộ.
class _Summary extends ConsumerWidget {
  const _Summary(this.faction);

  final Faction? faction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factions = ref.watch(factionProgressProvider);
    final rules = ref.watch(codexRulesProvider);
    final faction = this.faction;
    final progress = factions[faction];
    final owned =
        progress?.owned ??
        factions.values.fold<int>(0, (sum, it) => sum + it.owned);
    final total =
        progress?.total ??
        factions.values.fold<int>(0, (sum, it) => sum + it.total);
    final boost = progress == null
        ? ref.watch(codexBoostProvider(null))
        : StatBoost.of(rules.factionStats[faction]!, progress.percent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.factionCount(
                  faction == null
                      ? AppStrings.allFactions
                      : AppStrings.faction(faction),
                  owned,
                  total,
                ),
              ),
            ),
            Text(
              boost.isNone
                  ? AppStrings.codexNoBoost
                  : '${AppStrings.wholeTeam} ${boostText(boost)}',
              style: AppTextStyles.body.copyWith(color: AppColors.good),
            ),
          ],
        ),
        const SizedBox(height: 5),
        InkProgressBar(owned / total, height: 11),
        const SizedBox(height: 5),
        Text(
          switch (progress?.next) {
            _ when faction == null => AppStrings.codexHint,
            null => AppStrings.factionDone,
            final next => AppStrings.factionNext(
              next,
              AppStrings.faction(faction),
              AppStrings.boost(
                rules.factionStats[faction]!.index,
                rules.milestonePercent,
              ),
            ),
          },
          style: AppTextStyles.body.copyWith(
            color: AppColors.textMuted,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
